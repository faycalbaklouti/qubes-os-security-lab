#!/usr/bin/env python3
import os, re, sys, time, shutil, subprocess
sys.path.insert(0, "/srv/lanes/EXP-U64/work")
from run_dasharo_setup import QemuSerialSession, parse_pcrs_from_text

WORK = "/srv/lanes/EXP-U64/work"
ROM_D21 = f"{WORK}/roms/dasharo-q35-dasharo-a57f984e.rom"
ROM_D30 = f"{WORK}/roms/dasharo-q35-v0.3.0-rc2.rom"
DISK = f"{WORK}/test-linux-b.img"

def drain(s, wait_s=1.5):
    end = time.time() + wait_s
    while time.time() < end:
        s.read_some(0.2)

def enter_setup(s):
    assert s.wait_for(r"F2\s+to enter Setup", timeout=75), "No F2 prompt"
    assert s.wait_for(r"Boot Maintenance Manager|Select Language", timeout=60, spam_key=b"\x1bOQ", spam_interval=0.5), "Failed to enter Setup"
    drain(s, 1.0)

def save_f10(s):
    s.clear_buf()
    s.send(b"\x1b[21~")
    s.wait_for(r"Save|Submit|Confirm|Y", timeout=10)
    drain(s, 0.4)
    s.send(b"Y")
    drain(s, 0.8)
    s.send(b"\r")
    drain(s, 1.0)

def boot_rom_and_measure(name, rom_path, act_img=None, allow_reboot=False, timeout_s=240):
    rundir = f"{WORK}/runs/{name}"
    shutil.rmtree(rundir, ignore_errors=True)
    os.makedirs(f"{rundir}/tpm", exist_ok=True)
    shutil.copy2(rom_path, f"{rundir}/fw.rom")
    shutil.copy2(DISK, f"{rundir}/disk.img")
    act_arg = ""
    if act_img:
        shutil.copy2(act_img, f"{rundir}/act.img")
        act_arg = "-drive file=/run/u64/act.img,format=raw,if=none,id=hd1 -device ide-hd,drive=hd1,bus=ide.1"
    rb = "" if allow_reboot else "-no-reboot"
    inner = f"{rundir}/inner.sh"
    lines = [
        "#!/bin/bash",
        "set -euo pipefail",
        "swtpm_setup --tpm-state /run/u64/tpm --create-platform-cert --lock-nvram --tpm2 --pcr-banks sha256 >/run/u64/swtpm_setup.log 2>&1",
        "swtpm socket --tpm2 --tpmstate dir=/run/u64/tpm --flags startup-clear --terminate --ctrl type=unixio,path=/run/u64/tpm/sock --log file=/run/u64/swtpm.log,level=1 &",
        "SWPID=$!",
        "sleep 1",
        f'timeout {timeout_s} qemu-system-x86_64 -name "u64-{name}" -machine q35,smm=on,accel=tcg -cpu max -smp 1 -m 1024 {rb} -display none '
        f'-global driver=cfi.pflash01,property=secure,value=off -drive if=pflash,format=raw,unit=0,file=/run/u64/fw.rom '
        f'-drive file=/run/u64/disk.img,format=raw,if=none,id=hd0 -device ide-hd,drive=hd0,bus=ide.0 {act_arg} '
        f'-netdev user,id=net0 -device e1000e,netdev=net0 '
        f'-chardev socket,id=chrtpm,path=/run/u64/tpm/sock -tpmdev emulator,id=tpm0,chardev=chrtpm -device tpm-tis,tpmdev=tpm0 '
        f'-serial file:/run/u64/serial.log || true',
        'kill "$SWPID" 2>/dev/null || true',
        'wait "$SWPID" 2>/dev/null || true',
    ]
    open(inner, "w").write("\n".join(lines) + "\n")
    os.chmod(inner, 0o755)
    subprocess.run(["nice", "-n", "19", "podman", "run", "--rm", "-v", f"{rundir}:/run/u64", "localhost/u64-swtpm:f41", "/run/u64/inner.sh"], check=True)
    txt = open(f"{rundir}/serial.log", errors="replace").read()
    return parse_pcrs_from_text(txt).get("sha256", {}), txt

def run_setup_edit(tag, base_rom, edit_fn):
    sess = QemuSerialSession(f"setup-edit-{tag}", base_rom, DISK)
    sess.start(allow_reboot=False)
    try:
        enter_setup(sess)
        edit_fn(sess)
        save_f10(sess)
        drain(sess, 1.0)
    finally:
        sess.close()
    out_rom = f"{WORK}/tamper_roms/dasharo-{tag}.rom"
    shutil.copy2(f"{WORK}/runs/setup-edit-{tag}/fw.rom", out_rom)
    return out_rom

def edit_netboot(s):
    for _ in range(3): s.send(b"\x1b[B"); drain(s, 0.3)
    s.send(b"\r"); s.wait_for(r"Dasharo Security Options", timeout=15); drain(s, 0.5)
    s.send(b"\x1b[B"); drain(s, 0.3)
    s.send(b"\r"); s.wait_for(r"Networking Options", timeout=15); drain(s, 0.6)
    s.send(b" "); drain(s, 0.6)

def edit_usb_ms(s):
    for _ in range(3): s.send(b"\x1b[B"); drain(s, 0.3)
    s.send(b"\r"); s.wait_for(r"Dasharo Security Options", timeout=15); drain(s, 0.5)
    for _ in range(2): s.send(b"\x1b[B"); drain(s, 0.3)
    s.send(b"\r"); s.wait_for(r"USB Configuration", timeout=15); drain(s, 0.6)
    s.send(b"\x1b[B"); drain(s, 0.3)
    s.send(b" "); drain(s, 0.6)

def edit_ps2_off(s):
    for _ in range(3): s.send(b"\x1b[B"); drain(s, 0.3)
    s.send(b"\r"); s.wait_for(r"Dasharo Security Options", timeout=15); drain(s, 0.5)
    for _ in range(3): s.send(b"\x1b[B"); drain(s, 0.3)
    s.send(b"\r"); s.wait_for(r"Chipset Configuration", timeout=15); drain(s, 0.6)
    s.send(b" "); drain(s, 0.6)

def edit_oprom_disable(s):
    for _ in range(3): s.send(b"\x1b[B"); drain(s, 0.3)
    s.send(b"\r"); s.wait_for(r"Dasharo Security Options", timeout=15); drain(s, 0.5)
    for _ in range(4): s.send(b"\x1b[B"); drain(s, 0.3)
    s.send(b"\r"); s.wait_for(r"PCI/PCIe Configuration", timeout=15); drain(s, 0.6)
    s.send(b"\x1b[B"); drain(s, 0.4)
    s.send(b"\r"); drain(s, 0.6)
    s.send(b"\x1b[A"); drain(s, 0.3)
    s.send(b"\r"); drain(s, 0.6)

def edit_set_admin_password(s):
    s.send(b"\x1b[B"); drain(s, 0.3)
    s.send(b"\r"); s.wait_for(r"Password Management", timeout=15); drain(s, 0.6)
    s.send(b"\r"); drain(s, 0.8)
    s.send(b"TestPass123!\r"); drain(s, 0.8)
    s.send(b"TestPass123!\r"); drain(s, 0.8)
    s.send(b"\r"); drain(s, 0.8)

def edit_enable_secure_boot(s):
    for _ in range(2): s.send(b"\x1b[B"); drain(s, 0.3)
    s.send(b"\r"); s.wait_for(r"Device Manager", timeout=15); drain(s, 0.6)
    for _ in range(4):
        s.clear_buf()
        s.send(b"\x1b[B"); drain(s, 0.4)
        if "Secure Boot" in s.buf:
            break
    s.send(b"\r"); s.wait_for(r"Secure Boot|Attempt Secure Boot", timeout=15); drain(s, 0.6)
    s.send(b"\x1b[B"); drain(s, 0.4)
    s.send(b" "); drain(s, 0.6)

def edit_d21_sb_and_pw(s):
    edit_enable_secure_boot(s)
    save_f10(s)
    s.send(b"\x1b"); drain(s, 0.8)
    s.send(b"\x1b"); s.wait_for(r"Boot Maintenance Manager|Select Language", timeout=15); drain(s, 0.6)
    s.send(b"\x1b[A"); drain(s, 0.4)
    s.send(b"\r"); s.wait_for(r"Password Management", timeout=15); drain(s, 0.6)
    s.send(b"\r"); drain(s, 0.8)
    s.send(b"TestPass123!\r"); drain(s, 0.8)
    s.send(b"TestPass123!\r"); drain(s, 0.8)
    s.send(b"\r"); drain(s, 0.8)

print("=== Initializing persistent baseline SMMSTORE ROM for v0.3.0-rc2 ===")
p_base30, _ = boot_rom_and_measure("d30-setup-base0", ROM_D30)
base30_rom = f"{WORK}/runs/d30-setup-base0/fw.rom"
p_base30_b2, _ = boot_rom_and_measure("d30-setup-base", base30_rom)
print("BASE30_B2:", {k: p_base30_b2.get(k, "-")[:16] for k in (0, 1, 2, 4, 7)})

cases = [
    ("D2-netboot-on", base30_rom, edit_netboot),
    ("D3-usb-ms-off", base30_rom, edit_usb_ms),
    ("D4-ps2-off", base30_rom, edit_ps2_off),
    ("D5-oprom-off", base30_rom, edit_oprom_disable),
    ("D6-setup-pw-set", base30_rom, edit_set_admin_password),
    ("D7-secureboot-on", base30_rom, edit_enable_secure_boot),
]

results = {}
for tag, brom, fn in cases:
    print(f"\n--- Running {tag} ---")
    mod_rom = run_setup_edit(tag, brom, fn)
    pm, txt = boot_rom_and_measure(f"d30-{tag}", mod_rom)
    diffs = [f"PCR{i}" for i in range(10) if pm.get(i) != p_base30_b2.get(i)]
    sb_line = re.findall(r"SecureBoot-8be4df61[^\n]+", txt)
    print(f"RESULT {tag}: dumps={txt.count('U64_DUMP_DONE')} diffs_0_9={diffs} sb={sb_line}")
    for k in (0, 1, 2, 4, 7):
        print(f"  PCR{k:02d}={pm.get(k,'-')[:16]}")
    results[tag] = {"diffs_0_9": diffs, "pcrs": {str(k): pm.get(k) for k in range(10)}}

print("\n--- Running d21-SB-PW-U2 (Secure Boot ON + Admin Password SET + Unsigned EmbeddedDriver Capsule!) ---")
p_base21, _ = boot_rom_and_measure("d21-setup-base0", ROM_D21)
base21_rom = f"{WORK}/runs/d21-setup-base0/fw.rom"
sbpw_rom = run_setup_edit("d21-sbpw", base21_rom, edit_d21_sb_and_pw)
pm_sbpw, txt_sbpw = boot_rom_and_measure("d21-sbpw-u2", sbpw_rom, act_img=f"{WORK}/tamper_roms/act-U2.img", allow_reboot=True, timeout_s=300)
marks = re.findall(r"SecureBoot-8be4df61[^\n]+|UNSIGNED_EMBEDDED_DRIVER_EXECUTED_IN_DXE|GetVariable\([^)]+\)[^\r\n]*|CAP_WRITE_RC=\d+", txt_sbpw)
print("RESULT d21-sbpw-u2:", "dumps=", txt_sbpw.count("U64_DUMP_DONE"), "marks=", marks[:12])

print("SETUP_MATRIX_ALL_DONE")
