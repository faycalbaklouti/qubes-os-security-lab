#!/usr/bin/env python3
"""Run 2: Full item-by-item QEMU board QA + normal kexec regression for linuxboot/heads#2280.

Boots stock and patched qemu-coreboot-fbwhiptail-tpm2 ROMs in QEMU with swtpm (TPM 2.0)
and usb_media.raw attached via xHCI usb-storage.
Tests all 3 items of linuxboot/heads#2280 plus normal-boot kexec regression:
  1. Untrusted USB grub.cfg eval injection (kexec-parse-boot.sh)
  2. Untrusted USB BLS eval + sed '@' injection (kexec-parse-bls.sh)
  3. Renamed validly GPG-signed ISO filename -> gpgv.sh PASS -> kexec-boot.sh eval injection
  4. BusyBox 1.36.1 cpio -i -d directory traversal via unpack_initramfs.sh overwriting /bin/lock_chip.sh
  5. CONFIG_RESTRICTED_BOOT=y unsigned ISO gate in kexec-iso-init.sh (real fbwhiptail dialog vs DIE)
  6. Normal-boot regression: signed clean ISO -> unpack_initramfs.sh -> kexec-parse-boot.sh ->
     kexec-boot.sh -> tpmr.sh kexec_finalize -> kexec -e booting Linux 6.1.8 on /dev/ttyS0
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
USB_IMG = os.path.join(E2E, "usb_media.raw")
ROMS = {
    "stock": os.path.join(BASE, "heads-stock/build/x86/qemu-coreboot-fbwhiptail-tpm2/heads-qemu-coreboot-fbwhiptail-tpm2-202612110819-v0.2.1-3340-gca3541e.rom"),
    "patched": os.path.join(BASE, "heads-patched/build/x86/qemu-coreboot-fbwhiptail-tpm2/heads-qemu-coreboot-fbwhiptail-tpm2-202612110819-v0.2.1-3340-gca3541e-dirty.rom"),
}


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


def send_and_wait(ser, sbuf, cmd, marker, timeout=45.0):
    off = len(sbuf)
    ser.sendall((cmd.rstrip("\n") + "\n").encode("ascii"))
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        pump(ser, sbuf)
        txt = sbuf[off:].decode("latin1", errors="replace")
        # Require marker on its own output line (not just echoed command)
        if f"\n{marker}" in txt or f"\r{marker}" in txt:
            time.sleep(0.2)
            pump(ser, sbuf)
            return sbuf[off:].decode("latin1", errors="replace")
        time.sleep(0.08)
    pump(ser, sbuf)
    return sbuf[off:].decode("latin1", errors="replace")


def run_matrix(label, rom_path):
    odir = os.path.join(E2E, f"matrix-{label}")
    shutil.rmtree(odir, ignore_errors=True)
    os.makedirs(odir)
    tpmdir = f"/tmp/b2d-vtpm-mat-{label}"
    shutil.rmtree(tpmdir, ignore_errors=True)
    os.makedirs(tpmdir)
    subprocess.run(
        ["swtpm_setup", "--tpm2", "--tpm-state", tpmdir, "--create-platform-cert", "--lock-nvram"],
        check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
    )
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
        "-drive", f"file={USB_IMG},if=none,id=usb-fd-drive,format=raw,readonly=on",
        "-device", "usb-storage,bus=usb.0,drive=usb-fd-drive",
        "-serial", f"unix:{sersock},server,nowait",
        "-monitor", f"unix:{monsock},server,nowait",
    ]
    qp = subprocess.Popen(qcmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    sbuf = bytearray()
    mbuf = bytearray()
    res = {"label": label, "rom": os.path.basename(rom_path), "sections": {}}

    try:
        ser = connect_sock(sersock)
        mon = connect_sock(monsock)

        # Wait for initial fbwhiptail dialog on /dev/fb0 BEFORE entering serial recovery shell
        deadline = time.monotonic() + 45.0
        while time.monotonic() < deadline:
            pump(ser, sbuf)
            if "whiptail --background-gradient" in sbuf.decode("latin1", errors="replace"):
                break
            time.sleep(0.1)
        time.sleep(1.5)
        res["vga_gui_dims"] = screendump(mon, mbuf, os.path.join(odir, "gui.ppm"), os.path.join(odir, f"heads-{label}-gui.png"))

        ser.sendall(b"\n")

        deadline = time.monotonic() + 20.0
        while time.monotonic() < deadline:
            pump(ser, sbuf)
            if "Starting recovery shell" in sbuf.decode("latin1", errors="replace"):
                break
            time.sleep(0.1)
        time.sleep(1.5)
        pump(ser, sbuf)

        # Silence kernel debug console chatter so serial output is crystal clean!
        send_and_wait(ser, sbuf, "dmesg -n 1; echo PROMPT_READY", "PROMPT_READY", timeout=10.0)

        # Section 0: Env, TPM2, mount USB via real Heads mount-usb.sh
        cmd0 = r"""
echo "=== SEC0_ENV ==="
. /etc/functions.sh
uname -a
fw_version
ls -la --full-time /bin/lock_chip.sh
sha256sum /bin/lock_chip.sh
tpm2 getcap properties-variable | grep -E 'TPM2_PT_PERMANENT|platformAuthSet|ownerAuthSet' || true
mount-usb.sh --whole-disk >/tmp/mount_usb.log 2>&1 || true
cat /proc/mounts | grep /media || true
ls -la /media
echo SEC0_DONE
"""
        res["sections"]["env"] = send_and_wait(ser, sbuf, cmd0, "SEC0_DONE", timeout=60.0)

        # Section 1: Untrusted USB grub.cfg (kexec-parse-boot.sh)
        cmd1 = r"""
echo "=== SEC1_GRUB_EVAL ==="
rm -f /tmp/pwn_grub_title /tmp/pwn_grub_append
kexec-parse-boot.sh /media/case1_grub_usb /media/case1_grub_usb/boot/grub/grub.cfg
echo "EXIT=$?"
echo "TITLE_MARKER:"
cat /tmp/pwn_grub_title 2>&1 || echo "ABSENT"
echo "APPEND_MARKER:"
cat /tmp/pwn_grub_append 2>&1 || echo "ABSENT"
echo SEC1_DONE
"""
        res["sections"]["grub_eval"] = send_and_wait(ser, sbuf, cmd1, "SEC1_DONE", timeout=20.0)

        # Section 2: Untrusted USB BLS (kexec-parse-bls.sh with 3rd blsdir arg, matching /etc/functions.sh:2804)
        cmd2 = r"""
echo "=== SEC2_BLS_EVAL_SED ==="
rm -f /tmp/pwn_bls_title /tmp/pwn_bls_opt /tmp/bls_no_at.cfg
echo "--- 2a: default_kernelopts with @ ---"
kexec-parse-bls.sh /media/case2_bls_usb /media/case2_bls_usb/boot/grub/grub.cfg /media/case2_bls_usb/boot/loader/entries 2>&1 || true
echo "--- 2b: BLS title + options eval ---"
printf "set default_kernelopts='ro console=ttyS0'\nblscfg\n" >/tmp/bls_no_at.cfg
kexec-parse-bls.sh /media/case2_bls_usb /tmp/bls_no_at.cfg /media/case2_bls_usb/boot/loader/entries 2>&1
echo "EXIT=$?"
echo "BLS_TITLE_MARKER:"
cat /tmp/pwn_bls_title 2>&1 || echo "ABSENT"
echo "BLS_OPT_MARKER:"
cat /tmp/pwn_bls_opt 2>&1 || echo "ABSENT"
rm -f /tmp/bls_no_at.cfg
echo SEC2_DONE
"""
        res["sections"]["bls_eval"] = send_and_wait(ser, sbuf, cmd2, "SEC2_DONE", timeout=20.0)

        # Section 3: Renamed validly GPG-signed ISO -> gpgv.sh PASS -> kexec-boot.sh eval
        cmd3 = r"""
echo "=== SEC3_RENAMED_SIGNED_ISO ==="
gpg --homedir=/etc/distro --import /media/test-distro-pub.gpg 2>&1
RENAMED_ISO='/media/Qubes$(id>pwn_iso_marker).iso'
gpgv.sh --homedir=/etc/distro/ "$RENAMED_ISO.sig" "$RENAMED_ISO" 2>&1
echo "GPGV_EXIT=$?"
mkdir -p /tmp/iso_mnt
mount -t iso9660 -o loop "$RENAMED_ISO" /tmp/iso_mnt
ISO_ENTRY=$(kexec-parse-boot.sh /tmp/iso_mnt /tmp/iso_mnt/boot/grub/grub.cfg | head -n 1)
echo "ISO_ENTRY=$ISO_ENTRY"
rm -f /tmp/pwn_iso_marker /pwn_iso_marker
(cd /tmp && printf 'n\n' | HEADS_TTY= kexec-boot.sh -b /tmp/iso_mnt -e "$ISO_ENTRY" -a 'iso-scan/filename=/Qubes$(id>pwn_iso_marker).iso findiso=/Qubes$(id>pwn_iso_marker).iso' 2>&1) || true
echo "ISO_NAME_MARKER:"
cat /tmp/pwn_iso_marker 2>&1 || echo "ABSENT"
umount /tmp/iso_mnt
echo SEC3_DONE
"""
        res["sections"]["renamed_iso"] = send_and_wait(ser, sbuf, cmd3, "SEC3_DONE", timeout=30.0)

        # Section 4: BusyBox 1.36.1 cpio traversal via unpack_initramfs.sh overwriting /bin/lock_chip.sh
        cmd4 = r"""
echo "=== SEC4_CPIO_TRAVERSAL ==="
cp -p /bin/lock_chip.sh /tmp/lock_chip.sh.bak
echo "LOCK_CHIP_BEFORE:"
sha256sum /bin/lock_chip.sh
mount -t iso9660 -o loop /media/hostile-cpio.iso /tmp/iso_mnt
UNPACK_DIR=$(mktemp -p /tmp -d)
echo "UNPACK_DIR=$UNPACK_DIR"
printf '\n' | HEADS_TTY= unpack_initramfs.sh /tmp/iso_mnt/boot/initrd.img "$UNPACK_DIR" 2>&1 || echo "UNPACK_RC=$?"
echo "LOCK_CHIP_AFTER_UNPACK_INITRAMFS:"
sha256sum /bin/lock_chip.sh
head -n 3 /bin/lock_chip.sh
echo "DIRECT_BUSYBOX_CPIO_TEST:"
cp -p /tmp/lock_chip.sh.bak /bin/lock_chip.sh
UNPACK_DIR2=$(mktemp -p /tmp -d)
gunzip < /media/hostile_initrd.cpio.gz | (cd "$UNPACK_DIR2" && /bin/busybox cpio -i -d 2>&1) || true
sha256sum /bin/lock_chip.sh
head -n 3 /bin/lock_chip.sh
ls -la "$UNPACK_DIR2/bin/lock_chip.sh" 2>&1 || true
cp -p /tmp/lock_chip.sh.bak /bin/lock_chip.sh
rm -rf "$UNPACK_DIR" "$UNPACK_DIR2" /tmp/lock_chip.sh.bak
umount /tmp/iso_mnt
echo SEC4_DONE
"""
        res["sections"]["cpio_traversal"] = send_and_wait(ser, sbuf, cmd4, "SEC4_DONE", timeout=30.0)

        # Section 5: CONFIG_RESTRICTED_BOOT=y unsigned ISO gate in kexec-iso-init.sh
        # Start kexec-iso-init.sh, wait 3s, capture VGA screenshot WHILE stock fbwhiptail UNSIGNED ISO WARNING is on /dev/fb0
        # (or patched DIE error banner is on /dev/fb0), then check PID status and clean up.
        cmd5_start = r"""
echo "=== SEC5_RESTRICTED_BOOT_ISO ==="
cp /tmp/config /tmp/config.bak
echo 'export CONFIG_RESTRICTED_BOOT=y' >> /tmp/config
kexec-iso-init.sh /media/hostile-cpio.iso hostile-cpio.iso /dev/sda </dev/null >/tmp/sec5.out 2>&1 &
PID=$!
sleep 3
echo SEC5_READY_FOR_SHOT
"""
        if label == "patched":
            cmd5_start = cmd5_start.replace("kexec-iso-init.sh /media", "HEADS_TTY= kexec-iso-init.sh /media")
        out5a = send_and_wait(ser, sbuf, cmd5_start, "SEC5_READY_FOR_SHOT", timeout=20.0)
        res["vga_sec5_dims"] = screendump(mon, mbuf, os.path.join(odir, "sec5.ppm"), os.path.join(odir, f"heads-{label}-sec5.png"))
        cmd5_end = r"""
if kill -0 $PID 2>/dev/null; then
  echo "STILL_RUNNING_AT_PROMPT=yes"
  kill $PID 2>/dev/null || true
  pkill -f whiptail 2>/dev/null || true
  wait $PID 2>/dev/null || true
else
  wait $PID
  echo "EXITED_IMMEDIATELY_RC=$?"
fi
grep /boot /proc/mounts || echo "BOOT_NOT_MOUNTED"
mv /tmp/config.bak /tmp/config
echo SEC5_DONE
"""
        out5b = send_and_wait(ser, sbuf, cmd5_end, "SEC5_DONE", timeout=15.0)
        res["sections"]["restricted_boot"] = out5a + out5b

        # Section 6: Normal-boot regression (signed clean ISO -> unpack_initramfs.sh -> kexec-parse-boot.sh -> kexec-boot.sh -> tpmr.sh kexec_finalize -> kexec -e!)
        cmd6 = r"""
echo "=== SEC6_NORMAL_KEXEC_REGRESSION ==="
gpgv.sh --homedir=/etc/distro/ /media/clean-signed.iso.sig /media/clean-signed.iso 2>&1
echo "CLEAN_GPGV_EXIT=$?"
mount -t iso9660 -o loop /media/clean-signed.iso /boot
CLEAN_UNPACK=$(mktemp -p /tmp -d)
unpack_initramfs.sh /boot/boot/initrd.img "$CLEAN_UNPACK" 2>&1
echo "CLEAN_UNPACK_EXIT=$?"
ls -la "$CLEAN_UNPACK/lib/modules/6.1.8/ext4.ko"
CLEAN_ENTRY=$(kexec-parse-boot.sh /boot /boot/boot/grub/grub.cfg | head -n 1)
echo "CLEAN_ENTRY=$CLEAN_ENTRY"
sed -i 's/CONFIG_DEBUG_OUTPUT=.*/CONFIG_DEBUG_OUTPUT="n"/' /tmp/config
echo "STARTING_REAL_KEXEC_BOOT"
kexec-boot.sh -b /boot -e "$CLEAN_ENTRY" -a "console=ttyS0" 2>&1
"""
        off6 = len(sbuf)
        ser.sendall(cmd6.encode("ascii"))
        deadline = time.monotonic() + 30.0
        kexec_booted = False
        while time.monotonic() < deadline:
            pump(ser, sbuf)
            txt = sbuf[off6:].decode("latin1", errors="replace")
            if "Linux version 6.1.8" in txt:
                kexec_booted = True
                time.sleep(1.5)
                pump(ser, sbuf)
                break
            time.sleep(0.1)
        res["sections"]["normal_kexec"] = sbuf[off6:].decode("latin1", errors="replace")
        res["normal_kexec_booted_kernel"] = kexec_booted

        open(os.path.join(odir, "serial.log"), "wb").write(sbuf)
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
    results = []
    for label in ("stock", "patched"):
        print(f"=== Running full Heads QEMU matrix on {label} ===", flush=True)
        r = run_matrix(label, ROMS[label])
        results.append(r)
        for k, v in r["sections"].items():
            print(f"--- [{label}] {k} ---")
            print(v[-1500:] if len(v) > 1500 else v)
        print(f"[{label}] normal_kexec_booted_kernel={r['normal_kexec_booted_kernel']}", flush=True)
    out = os.path.join(E2E, "matrix_results.json")
    with open(out, "w") as f:
        json.dump(results, f, indent=2)
    print(f"Saved {out}")


if __name__ == "__main__":
    main()
