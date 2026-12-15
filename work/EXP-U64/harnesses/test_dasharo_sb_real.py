#!/usr/bin/env python3
import os, re, shutil, subprocess, sys, time
sys.path.insert(0, "/srv/lanes/EXP-U64/work")
from run_dasharo_setup import QemuSerialSession, parse_pcrs_from_text

WORK = "/srv/lanes/EXP-U64/work"
BASE_ROM = f"{WORK}/runs/d30-setup-base0/fw.rom"
DISK = f"{WORK}/test-linux-b.img"

def drain(s, wait_s=1.2):
    end = time.time() + wait_s
    while time.time() < end:
        s.read_some(0.2)

sess = QemuSerialSession("d30-D7-sb-inspect", BASE_ROM, DISK)
sess.start(allow_reboot=False)
try:
    assert sess.wait_for(r"F2\s+to enter Setup", timeout=75)
    assert sess.wait_for(r"Boot Maintenance Manager|Select Language", timeout=60, spam_key=b"\x1bOQ", spam_interval=0.5)
    drain(sess, 1.0)
    for _ in range(2):
        sess.send(b"\x1b[B"); drain(sess, 0.3)
    sess.send(b"\r"); sess.wait_for(r"Device Manager", timeout=15); drain(sess, 0.8)
    for step in range(6):
        sess.clear_buf()
        sess.send(b"\x1b[B"); drain(sess, 0.5)
        if "Secure Boot" in sess.buf:
            print(f"Highlighted Secure Boot at Down x{step+1}")
            break
    sess.clear_buf()
    sess.send(b"\r"); sess.wait_for(r"Secure Boot", timeout=15); drain(sess, 1.0)
    print("=== SECURE BOOT MENU BEFORE TOGGLE ===")
    for ln in [l.strip() for l in sess.buf.splitlines() if l.strip()][-25:]:
        print(" ", ln[:120])
    sess.clear_buf()
    sess.send(b"\x1b[B"); drain(sess, 0.8)
    sess.send(b" "); drain(sess, 1.5)
    print("=== AFTER DOWN+SPACE ON ROW 1 (Enable Secure Boot) ===")
    for ln in [l.strip() for l in sess.buf.splitlines() if l.strip()][-20:]:
        print(" ", ln[:120])
    sess.send(b"\x1b"); drain(sess, 1.0)
finally:
    sess.close()

mod_rom = f"{WORK}/tamper_roms/dasharo-D7-sb-real.rom"
shutil.copy2(f"{WORK}/runs/d30-D7-sb-inspect/fw.rom", mod_rom)

b0 = open(BASE_ROM, "rb").read()
m0 = open(mod_rom, "rb").read()
td = [i for i in range(0x9000, 0xa000) if b0[i] != m0[i]]
if td:
    chunk = m0[min(td):max(td)+1]
    idx = chunk.find(b"S\x00e\x00c\x00u\x00r\x00e\x00B\x00o\x00o\x00t\x00E\x00n\x00a\x00b\x00l\x00e\x00\x00\x00")
    print("SMMSTORE diff bytes:", len(chunk), "SecureBootEnable val tail:", chunk[idx+34:idx+42].hex() if idx >= 0 else "not found")

rundir = f"{WORK}/runs/d30-D7-sb-real-boot"
shutil.rmtree(rundir, ignore_errors=True)
os.makedirs(f"{rundir}/tpm", exist_ok=True)
shutil.copy2(mod_rom, f"{rundir}/fw.rom")
shutil.copy2(DISK, f"{rundir}/disk.img")
inner = f"{rundir}/inner.sh"
open(inner, "w").write(
    "#!/bin/bash\nset -euo pipefail\n"
    "swtpm_setup --tpm-state /run/u64/tpm --create-platform-cert --lock-nvram --tpm2 --pcr-banks sha256 >/dev/null 2>&1\n"
    "swtpm socket --tpm2 --tpmstate dir=/run/u64/tpm --flags startup-clear --terminate --ctrl type=unixio,path=/run/u64/tpm/sock &\n"
    "SWPID=$!; sleep 1\n"
    "timeout 90 qemu-system-x86_64 -machine q35,smm=on,accel=tcg -cpu max -smp 1 -m 1024 -no-reboot -display none "
    "-global driver=cfi.pflash01,property=secure,value=off -drive if=pflash,format=raw,unit=0,file=/run/u64/fw.rom "
    "-drive file=/run/u64/disk.img,format=raw,if=none,id=hd0 -device ide-hd,drive=hd0,bus=ide.0 "
    "-netdev user,id=net0 -device e1000e,netdev=net0 "
    "-chardev socket,id=chrtpm,path=/run/u64/tpm/sock -tpmdev emulator,id=tpm0,chardev=chrtpm -device tpm-tis,tpmdev=tpm0 "
    "-serial file:/run/u64/serial.log || true\n"
    "kill $SWPID 2>/dev/null || true\n"
)
os.chmod(inner, 0o755)
subprocess.run(["nice", "-n", "19", "podman", "run", "--rm", "-v", f"{rundir}:/run/u64", "localhost/u64-swtpm:f41", "/run/u64/inner.sh"], check=True)
txt = open(f"{rundir}/serial.log", errors="replace").read()
print("D7_REAL_BOOT bytes=", len(txt), "dumps=", txt.count("U64_DUMP_DONE"))
for ln in txt.splitlines():
    if any(k in ln for k in ["SecureBoot-8be4", "Access Denied", "Violation", "PCR07:", "PCR01:", "Image failed"]):
        print(" ", ln[:140])
