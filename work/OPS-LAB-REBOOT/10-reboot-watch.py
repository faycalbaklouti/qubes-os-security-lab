#!/usr/bin/env python3
# OPS-LAB-REBOOT: guest-level reboot of main lab dom0, LUKS unlock via QMP, wait for hvc1.
import socket, json, time, subprocess, sys
from pathlib import Path

VM = "/srv/qubes-lab/vm"
RUN = Path("/srv/qubes-lab/runs/ops-lab-reboot-20261212")
LOG = Path(VM + "/com1-boot.log")

def qmp(cmds):
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(5)
    s.connect(VM + "/qmp.sock")
    s.recv(4096)
    s.sendall(json.dumps({"execute": "qmp_capabilities"}).encode() + b"\n")
    s.recv(4096)
    for c in cmds:
        s.sendall(json.dumps(c).encode() + b"\n")
        time.sleep(0.06)
        s.recv(4096)
    s.close()

def send_text(text):
    qmp([{"execute": "send-key", "arguments": {"keys": [{"type": "qcode", "data": "ret" if ch == "\n" else ch}]}} for ch in text])

def shot(name):
    try:
        qmp([{"execute": "screendump", "arguments": {"filename": str(RUN / (name + ".ppm"))}}])
        subprocess.run(["convert", str(RUN / (name + ".ppm")), str(RUN / (name + ".png"))], timeout=30)
    except Exception as e:
        print("shot failed", e, flush=True)

def hvc_ready():
    r = subprocess.run(["flock", "-w", "20", VM + "/hvc1.lock", "python3", "/srv/qubes-lab/scripts/dom0-exec.py",
                        "cat /proc/sys/kernel/random/boot_id; uname -r", "15"], capture_output=True, text=True)
    return r.returncode == 0, r.stdout.strip()

def log_new():
    return LOG.read_bytes()[off:].decode(errors="ignore")

off = LOG.stat().st_size
t0 = time.time()
def el(): return f"[{time.time()-t0:5.0f}s]"
print(el(), "LOG_OFFSET", off, flush=True)
r = subprocess.run(["flock", "-w", "60", VM + "/hvc1.lock", "python3", "/srv/qubes-lab/scripts/dom0-exec.py",
                    "cat /proc/sys/kernel/random/boot_id; sync; (sleep 2; systemctl reboot) >/dev/null 2>&1 &", "30"],
                   capture_output=True, text=True)
print(el(), "REBOOT_CMD rc", r.returncode, r.stdout.strip(), flush=True)

# wait for new kernel start + disk attached
stage = "wait-kernel"
disk_t = None
sends = 0
last_send = 0
while time.time() - t0 < 1500:
    txt = log_new()
    if stage == "wait-kernel":
        if "Linux version" in txt:
            line = [l for l in txt.splitlines() if "Linux version" in l][-1]
            print(el(), "KERNEL:", line[:120], flush=True)
            stage = "wait-disk"
    elif stage == "wait-disk":
        if "Attached SCSI disk" in txt and "bochs-drmdrmfb" in txt:
            disk_t = time.time()
            print(el(), "disk + fb up", flush=True)
            stage = "wait-prompt"
    elif stage == "wait-prompt":
        if time.time() - disk_t > 25:
            shot("luks-prompt")
            print(el(), "sending LUKS passphrase via QMP", flush=True)
            send_text("<lab-luks-passphrase>\n")
            sends += 1
            last_send = time.time()
            stage = "wait-root"
    elif stage == "wait-root":
        if "EXT4-fs (dm-" in txt or "Received SIGTERM from PID 1" in txt:
            print(el(), "root mounted / switch-root", flush=True)
            stage = "wait-hvc"
        elif time.time() - last_send > 120 and sends < 4:
            shot(f"luks-retry{sends}")
            print(el(), "no root yet; resending passphrase", flush=True)
            send_text("<lab-luks-passphrase>\n")
            sends += 1
            last_send = time.time()
    elif stage == "wait-hvc":
        ok, out = hvc_ready()
        if ok:
            print(el(), "DOM0_READY", out.replace("\n", " | "), flush=True)
            shot("after-boot")
            sys.exit(0)
        time.sleep(10)
    time.sleep(3)
print(el(), "TIMEOUT stage", stage, flush=True)
shot("timeout")
print(log_new()[-3000:])
sys.exit(1)
