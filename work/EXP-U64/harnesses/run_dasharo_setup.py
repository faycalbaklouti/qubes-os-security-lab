#!/usr/bin/env python3
import os, re, sys, time, json, socket, select, shutil, subprocess

WORK = "/srv/lanes/EXP-U64/work"
ANSI_RE = re.compile(r"\x1b\[[0-9;?]*[ -/]*[@-~]|\x1b[@-Z\\-_]")

def strip_ansi(s):
    return ANSI_RE.sub("", s)

class QemuSerialSession:
    def __init__(self, name, rom, disk, keep_state=False, pcr_banks="sha256", extra_disk=None):
        self.name = name
        self.rundir = os.path.join(WORK, "runs", name)
        if not keep_state:
            shutil.rmtree(self.rundir, ignore_errors=True)
            os.makedirs(os.path.join(self.rundir, "tpm"), exist_ok=True)
            shutil.copy2(rom, os.path.join(self.rundir, "fw.rom"))
            shutil.copy2(disk, os.path.join(self.rundir, "disk.img"))
        else:
            if rom and os.path.abspath(rom) != os.path.abspath(os.path.join(self.rundir, "fw.rom")):
                shutil.copy2(rom, os.path.join(self.rundir, "fw.rom"))
        self.extra_disk = extra_disk
        if extra_disk:
            shutil.copy2(extra_disk, os.path.join(self.rundir, "act.img"))
        self.pcr_banks = pcr_banks
        self.raw_log = os.path.join(self.rundir, "serial-raw.log")
        self.clean_log = os.path.join(self.rundir, "serial-clean.log")
        self.sock_path = os.path.join(self.rundir, "serial.sock")
        self.proc = None
        self.sock = None
        self.buf = ""

    def start(self, allow_reboot=True):
        if os.path.exists(self.sock_path):
            os.unlink(self.sock_path)
        reboot_flag = "" if allow_reboot else "-no-reboot"
        act_arg = ""
        if self.extra_disk:
            act_arg = "-drive file=/run/u64/act.img,format=raw,if=none,id=hd1 -device ide-hd,drive=hd1,bus=ide.1"
        inner = os.path.join(self.rundir, "inner_interactive.sh")
        with open(inner, "w") as f:
            f.write(f"""#!/bin/bash
set -euo pipefail
if [ ! -f /run/u64/tpm/.init ]; then
  swtpm_setup --tpm-state /run/u64/tpm --create-platform-cert --lock-nvram --tpm2 --pcr-banks "{self.pcr_banks}" >/run/u64/swtpm_setup.log 2>&1
  touch /run/u64/tpm/.init
fi
swtpm socket --tpm2 --tpmstate dir=/run/u64/tpm --flags startup-clear --terminate \\
  --ctrl type=unixio,path=/run/u64/tpm/sock --log file=/run/u64/swtpm.log,level=1 &
SWPID=$!
sleep 1
qemu-system-x86_64 \\
  -name "u64-{self.name}" \\
  -machine q35,smm=on,accel=tcg \\
  -cpu max -smp 1 -m 1024 \\
  {reboot_flag} \\
  -display none \\
  -global driver=cfi.pflash01,property=secure,value=off \\
  -drive if=pflash,format=raw,unit=0,file=/run/u64/fw.rom \\
  -drive file=/run/u64/disk.img,format=raw,if=none,id=hd0 \\
  -device ide-hd,drive=hd0,bus=ide.0 \\
  {act_arg} \\
  -netdev user,id=net0 -device e1000e,netdev=net0 \\
  -chardev socket,id=chrtpm,path=/run/u64/tpm/sock \\
  -tpmdev emulator,id=tpm0,chardev=chrtpm \\
  -device tpm-tis,tpmdev=tpm0 \\
  -chardev socket,id=ser0,path=/run/u64/serial.sock,server=on,wait=off \\
  -serial chardev:ser0 || true
kill "$SWPID" 2>/dev/null || true
wait "$SWPID" 2>/dev/null || true
""")
        os.chmod(inner, 0o755)
        self.proc = subprocess.Popen(
            ["nice", "-n", "19", "podman", "run", "--rm", "-v", f"{self.rundir}:/run/u64", "localhost/u64-swtpm:f41", "/run/u64/inner_interactive.sh"],
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT
        )
        deadline = time.time() + 30
        while time.time() < deadline:
            if os.path.exists(self.sock_path):
                try:
                    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
                    s.connect(self.sock_path)
                    s.setblocking(False)
                    self.sock = s
                    break
                except OSError:
                    pass
            time.sleep(0.2)
        if not self.sock:
            raise RuntimeError(f"Failed to connect to {self.sock_path}")
        self.raw_f = open(self.raw_log, "ab")
        self.clean_f = open(self.clean_log, "a")

    def read_some(self, timeout=0.5):
        r, _, _ = select.select([self.sock], [], [], timeout)
        if not r:
            return ""
        try:
            data = self.sock.recv(65536)
        except OSError:
            return ""
        if not data:
            return ""
        self.raw_f.write(data)
        self.raw_f.flush()
        txt = strip_ansi(data.decode("utf-8", errors="replace"))
        self.clean_f.write(txt)
        self.clean_f.flush()
        self.buf += txt
        return txt

    def send(self, b):
        if isinstance(b, str):
            b = b.encode("ascii")
        self.sock.sendall(b)

    def wait_for(self, pattern, timeout=120, spam_key=None, spam_interval=0.5):
        end = time.time() + timeout
        last_spam = 0
        rx = re.compile(pattern)
        while time.time() < end:
            if spam_key and time.time() - last_spam >= spam_interval:
                self.send(spam_key)
                last_spam = time.time()
            self.read_some(0.25)
            if rx.search(self.buf):
                return True
            if self.proc.poll() is not None:
                self.read_some(0.1)
                return bool(rx.search(self.buf))
        return False

    def clear_buf(self):
        self.buf = ""

    def close(self):
        try:
            if self.sock:
                self.sock.close()
        except Exception:
            pass
        if self.proc and self.proc.poll() is None:
            self.proc.terminate()
            try:
                self.proc.wait(timeout=10)
            except subprocess.TimeoutExpired:
                self.proc.kill()
        try:
            self.raw_f.close()
            self.clean_f.close()
        except Exception:
            pass

def parse_pcrs_from_text(txt):
    pcrs = {}
    in_p = False
    for line in txt.splitlines():
        if line.strip() == "--- PCR_BANKS ---":
            in_p = True
            continue
        if in_p and line.startswith("--- "):
            in_p = False
            continue
        if in_p:
            m = re.match(r"\s*PCR(\d+):\s*([0-9A-Fa-f]{40,128})", line)
            if m:
                val = m.group(2).lower()
                alg = {40:"sha1", 64:"sha256", 96:"sha384", 128:"sha512"}.get(len(val), f"l{len(val)}")
                pcrs.setdefault(alg, {})[int(m.group(1))] = val
    return pcrs

if __name__ == "__main__":
    mode = sys.argv[1]
    rom = sys.argv[2]
    if mode == "discover":
        sess = QemuSerialSession("dasharo-menu-discover", rom, f"{WORK}/test-linux-b.img")
        sess.start(allow_reboot=False)
        try:
            ok = sess.wait_for(r"F2\s+to enter Setup", timeout=60)
            print("PROMPT:", ok)
            ok2 = sess.wait_for(r"Dasharo System Features|Device Manager|Continue", timeout=45, spam_key=b"\x1bOQ", spam_interval=0.4)
            print("SETUP_ENTERED:", ok2)
            time.sleep(1.5)
            sess.read_some(0.5)
            print("=== TOP MENU ===")
            print(sess.buf[-2000:])
        finally:
            sess.close()
