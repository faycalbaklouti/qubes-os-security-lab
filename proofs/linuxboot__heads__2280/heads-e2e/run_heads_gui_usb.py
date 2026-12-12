#!/usr/bin/env python3
"""Run 1: Unmodified graphical Heads USB-boot flow (gui-init.sh -> Boot from USB -> media-scan.sh).

Boots stock and patched qemu-coreboot-fbwhiptail-tpm2 ROMs in QEMU with swtpm (TPM 2.0)
and a bootable USB disk containing a crafted /boot/grub/grub.cfg.
Drives the real VGA fbwhiptail menu via QEMU monitor sendkey (no recovery shell used during trigger),
captures full-screen 1024x768 VGA PNGs, then inspects /tmp markers and TPM2 platformAuth state
via the serial recovery shell.
"""
import json
import os
import shutil
import socket
import subprocess
import time
from PIL import Image

BASE = "<workdir>"
E2E = os.path.join(BASE, "heads-e2e")
ROMS = {
    "stock": os.path.join(BASE, "heads-stock/build/x86/qemu-coreboot-fbwhiptail-tpm2/heads-qemu-coreboot-fbwhiptail-tpm2-202612110819-v0.2.1-3340-gca3541e.rom"),
    "patched": os.path.join(BASE, "heads-patched/build/x86/qemu-coreboot-fbwhiptail-tpm2/heads-qemu-coreboot-fbwhiptail-tpm2-202612110819-v0.2.1-3340-gca3541e-dirty.rom"),
}
BZIMAGE = os.path.join(BASE, "heads-stock/build/x86/qemu-coreboot-fbwhiptail-tpm2/bzImage")

# Build dedicated bootable USB image with ONLY /boot/grub/grub.cfg + /boot/vmlinuz (no ISOs)
usb_dir = os.path.join(E2E, "usb_grub_only_src")
usb_img = os.path.join(E2E, "usb_grub_only.raw")
shutil.rmtree(usb_dir, ignore_errors=True)
os.makedirs(os.path.join(usb_dir, "boot/grub"))
shutil.copy2(BZIMAGE, os.path.join(usb_dir, "boot/vmlinuz"))
with open(os.path.join(usb_dir, "boot/grub/grub.cfg"), "w") as f:
    f.write(
        "menuentry 'Normal OS Entry' {\n"
        "    linux /boot/vmlinuz console=ttyS0 ro\n"
        "}\n"
        "menuentry 'Crafted USB $(id>/tmp/pwn_gui_usb_title;tpm2_getcap properties-variable>/tmp/pwn_gui_tpm2)' {\n"
        "    linux /boot/vmlinuz console=ttyS0 $(id>/tmp/pwn_gui_usb_append) ro\n"
        "}\n"
    )
if os.path.exists(usb_img):
    os.unlink(usb_img)
subprocess.run(["truncate", "-s", "16M", usb_img], check=True)
subprocess.run(["/sbin/mkfs.ext4", "-q", "-F", "-L", "HEADS_USB_TEST", "-d", usb_dir, usb_img], check=True)


def connect_sock(path, timeout=15.0):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        try:
            s.connect(path)
            s.setblocking(False)
            return s
        except OSError:
            s.close()
            time.sleep(0.05)
    raise RuntimeError(f"Failed to connect to {path}")


def pump(sock, buf):
    while True:
        try:
            d = sock.recv(4096)
            if not d:
                break
            buf.extend(d)
        except BlockingIOError:
            break


def mon_cmd(mon, mbuf, cmd):
    mon.sendall((cmd.rstrip("\n") + "\n").encode("ascii"))
    time.sleep(0.25)
    pump(mon, mbuf)


def screendump(mon, mbuf, ppm, png):
    if os.path.exists(ppm):
        os.unlink(ppm)
    mon_cmd(mon, mbuf, f"screendump {ppm}")
    for _ in range(40):
        if os.path.exists(ppm) and os.path.getsize(ppm) > 1000:
            break
        time.sleep(0.05)
    img = Image.open(ppm)
    img.save(png, format="PNG")
    os.unlink(ppm)
    return list(img.size)


def run_gui_usb(label, rom_path):
    odir = os.path.join(E2E, f"gui-usb-{label}")
    shutil.rmtree(odir, ignore_errors=True)
    os.makedirs(odir)
    tpmdir = f"/tmp/b2d-vtpm-gui-{label}"
    shutil.rmtree(tpmdir, ignore_errors=True)
    os.makedirs(tpmdir)
    subprocess.run(["swtpm_setup", "--tpm2", "--tpm-state", tpmdir, "--create-platform-cert", "--lock-nvram"],
                   check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    tpmsock = os.path.join(tpmdir, "sock")
    sersock = os.path.join(odir, "ser.sock")
    monsock = os.path.join(odir, "mon.sock")
    disk = os.path.join(odir, "root.qcow2")
    subprocess.run(["qemu-img", "create", "-f", "qcow2", disk, "1G"], check=True, stdout=subprocess.DEVNULL)

    swtpm_p = subprocess.Popen([
        "swtpm", "socket", "--tpm2", "--tpmstate", f"dir={tpmdir}",
        "--flags", "startup-clear", "--terminate", "--ctrl", f"type=unixio,path={tpmsock}",
    ], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(0.5)

    qcmd = [
        "qemu-system-x86_64",
        "-machine", "q35,accel=kvm:tcg",
        "-rtc", "base=utc",
        "-smp", "2",
        "-vga", "std",
        "-display", "none",
        "-m", "1024M",
        "-bios", rom_path,
        "-drive", f"file={disk},if=virtio",
        "-object", "rng-random,filename=/dev/urandom,id=rng0",
        "-device", "virtio-rng-pci,rng=rng0",
        "-chardev", f"socket,id=chrtpm,path={tpmsock}",
        "-tpmdev", "emulator,id=tpm0,chardev=chrtpm",
        "-device", "tpm-tis,tpmdev=tpm0",
        "-device", "qemu-xhci,id=usb",
        "-device", "usb-tablet",
        "-drive", f"file={usb_img},if=none,id=usb-fd-drive,format=raw,readonly=on",
        "-device", "usb-storage,bus=usb.0,drive=usb-fd-drive",
        "-serial", f"unix:{sersock},server,nowait",
        "-monitor", f"unix:{monsock},server,nowait",
    ]
    qp = subprocess.Popen(qcmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    sbuf = bytearray()
    mbuf = bytearray()
    res = {"label": label, "rom": os.path.basename(rom_path)}
    try:
        ser = connect_sock(sersock)
        mon = connect_sock(monsock)

        # Wait for gui-init.sh to launch the initial fbwhiptail dialog on /dev/fb0
        deadline = time.monotonic() + 45.0
        while time.monotonic() < deadline:
            pump(ser, sbuf)
            pump(mon, mbuf)
            txt = sbuf.decode("latin1", errors="replace")
            if "whiptail --background-gradient" in txt:
                break
            time.sleep(0.1)
        time.sleep(1.5)
        pump(ser, sbuf)

        # Capture VGA screenshot 1: Heads initial GUI menu ("ERROR: No /boot Partition Found", 'u Boot from USB' highlighted)
        png1 = os.path.join(odir, f"heads-{label}-01-menu.png")
        res["shot_menu_dims"] = screendump(mon, mbuf, os.path.join(odir, "s1.ppm"), png1)

        # Press Enter on VGA console to choose 'u Boot from USB' (default first option!)
        mon_cmd(mon, mbuf, "sendkey ret")
        # Wait for usb-init.sh -> media-scan.sh usb -> mount-usb.sh -> kexec-select-boot.sh -> kexec-parse-boot.sh -> fbwhiptail menu
        deadline = time.monotonic() + 60.0
        while time.monotonic() < deadline:
            pump(ser, sbuf)
            pump(mon, mbuf)
            txt = sbuf.decode("latin1", errors="replace")
            if "whiptail --title Select your boot option" in txt:
                break
            time.sleep(0.15)
        time.sleep(1.5)
        pump(ser, sbuf)

        # Capture VGA screenshot 2: USB boot menu after scanning USB grub.cfg
        png2 = os.path.join(odir, f"heads-{label}-02-usb-scan.png")
        res["shot_usb_dims"] = screendump(mon, mbuf, os.path.join(odir, "s2.ppm"), png2)

        # Now press Enter on serial recovery shell ONLY to inspect /tmp markers created during the GUI USB scan
        ser.sendall(b"\n")
        deadline = time.monotonic() + 15.0
        while time.monotonic() < deadline:
            pump(ser, sbuf)
            if "Starting recovery shell" in sbuf.decode("latin1", errors="replace"):
                break
            time.sleep(0.1)
        time.sleep(1.5)
        pump(ser, sbuf)

        inspect_cmd = (
            "echo ===GUI_USB_INSPECT_START===\n"
            "ls -la /tmp/pwn_gui_* /tmp/kexec_options.txt 2>&1 || true\n"
            "echo ---pwn_gui_usb_title---\n"
            "cat /tmp/pwn_gui_usb_title 2>&1 || true\n"
            "echo ---pwn_gui_usb_append---\n"
            "cat /tmp/pwn_gui_usb_append 2>&1 || true\n"
            "echo ---pwn_gui_tpm2---\n"
            "grep -E 'platformAuthSet|TPM2_PT_PERMANENT' /tmp/pwn_gui_tpm2 2>&1 || true\n"
            "echo ---kexec_options---\n"
            "cat /tmp/kexec_options.txt 2>&1 || true\n"
            "echo ---debug_log_tail---\n"
            "tail -n 30 /tmp/debug.log 2>&1 || true\n"
            "echo ===GUI_USB_INSPECT_END===\n"
        )
        ser.sendall(inspect_cmd.encode("ascii"))
        deadline = time.monotonic() + 12.0
        while time.monotonic() < deadline:
            pump(ser, sbuf)
            if "===GUI_USB_INSPECT_END===" in sbuf.decode("latin1", errors="replace"):
                break
            time.sleep(0.1)

        full_txt = sbuf.decode("latin1", errors="replace")
        open(os.path.join(odir, "serial.log"), "wb").write(sbuf)
        idx = full_txt.find("===GUI_USB_INSPECT_START===")
        res["inspect"] = full_txt[idx:] if idx >= 0 else full_txt[-3000:]
        mon_cmd(mon, mbuf, "quit")
        ser.close()
        mon.close()
    finally:
        try:
            qp.terminate()
            qp.wait(timeout=5)
        except Exception:
            qp.kill()
        try:
            swtpm_p.terminate()
            swtpm_p.wait(timeout=5)
        except Exception:
            swtpm_p.kill()
        shutil.rmtree(tpmdir, ignore_errors=True)
    return res


def main():
    out = []
    for label in ("stock", "patched"):
        print(f"=== Running GUI USB-boot flow on {label} ===", flush=True)
        r = run_gui_usb(label, ROMS[label])
        out.append(r)
        print(r["inspect"], flush=True)
    with open(os.path.join(E2E, "gui_usb_results.json"), "w") as f:
        json.dump(out, f, indent=2)


if __name__ == "__main__":
    main()
