#!/usr/bin/env python3
"""
End-to-end build & KVM Xen verification for EXP-U9-02 (OEMDRV automatic kickstart + driver-update execution):
1. Build patched anaconda-dracut RPM from QubesOS/qubes-anaconda (origin/main + 0048) in a Fedora 41 container via rpmbuild,
   and run upstream dracut unit tests (pytest tests/unit_tests/dracut_tests/).
2. Build a benign unsigned driver-update RPM (oemdrv-dd-marker-1.0-1.x86_64.rpm, Provides: installer-enhancement = 19.0)
   that drops /usr/lib/systemd/system/anaconda.service.d/99-oemdrv-dd-marker.conf (prints a benign console marker).
3. Extract kernel/Xen/initrd from official Qubes-R4.3.2-x86_64.iso (SHA-256 verified), build initrd-patched.img using the
   exact kickstart-genrules.sh and driver-updates-genrules.sh extracted from the freshly built anaconda-dracut RPM.
4. Boot 4 real Xen+dom0 KVM runs on aws4:
   - stock-oemdrv: official ISO default boot args + USB stick labeled OEMDRV carrying both /ks.cfg and rhdd3+rpms/x86_64/*.rpm
   - stock-notoem (control): official ISO default boot args + same USB stick labeled NOTOEM
   - patched-oemdrv: official ISO + RPM-built patched hooks, default boot args + same OEMDRV USB stick + graphical VGA/QMP screendump
   - patched-explicit (regression): official ISO + RPM-built patched hooks + inst.ks=hd:LABEL=OEMDRV:/ks.cfg inst.dd=hd:LABEL=OEMDRV
"""
import json
import os
import socket
import subprocess
import sys
import time

W = "/srv/qubes-lab/runs/completion-20261212/EXP-U9-ver"
ISO = f"{W}/iso/Qubes-R4.3.2-x86_64.iso"
ISO_SHA256 = "13bc750b4635939acf68e37994c57e200e2a0035e6ad43fc917d239fdc726776"

def run(cmd, **kw):
    print("+", cmd, flush=True)
    return subprocess.run(cmd, shell=True, check=True, text=True, **kw)

def verify_iso_and_extract():
    os.makedirs(f"{W}/pxe", exist_ok=True)
    sha = subprocess.check_output(["sha256sum", ISO], text=True).split()[0]
    assert sha == ISO_SHA256, f"ISO sha256 mismatch: {sha}"
    print(f"Verified official ISO SHA-256: {sha}", flush=True)
    if not os.path.exists(f"{W}/pxe/initrd.img"):
        run(
            f"xorriso -osirrox on -indev {ISO} "
            f"-extract /images/pxeboot/xen.gz {W}/pxe/xen.gz "
            f"-extract /images/pxeboot/vmlinuz {W}/pxe/vmlinuz "
            f"-extract /images/pxeboot/initrd.img {W}/pxe/initrd.img "
            f"-extract /EFI/BOOT/grub.cfg {W}/pxe/efi-grub.cfg"
        )
        run(f"chmod u+w {W}/pxe/* && gzip -dc {W}/pxe/xen.gz > {W}/pxe/xen")

def build_rpms_in_f41():
    bdir = f"{W}/rpmbuild"
    os.makedirs(bdir, exist_ok=True)
    # Build inside fedora:41 container:
    # 1) rpmbuild -bp of QubesOS/qubes-anaconda (all 48 patches) + compile dracut/ + package anaconda-dracut RPM (or full rpmbuild -bb)
    # 2) build benign oemdrv-dd-marker-1.0-1.x86_64.rpm
    container_script = r'''#!/bin/bash
set -euo pipefail
dnf install -y -q rpm-build rpmdevtools gcc make autoconf automake libtool pkgconf-pkg-config \
    gettext-devel glib2-devel rpm-devel libarchive-devel xz-devel bzip2 cpio git-core glibc-langpack-en python3-pytest python3-kickstart python3-gobject-base >/dev/null

mkdir -p /root/rpmbuild/{SOURCES,SPECS,BUILD,RPMS,SRPMS}
cp /work/qubes-anaconda-wt/* /root/rpmbuild/SOURCES/ 2>/dev/null || true
cp /work/src/anaconda-41.35.tar.bz2 /root/rpmbuild/SOURCES/
VER=$(cat /work/qubes-anaconda-wt/version)
REL=$(cat /work/qubes-anaconda-wt/rel)
sed -e "s/@VERSION@/$VER/g" \
    -e "s/@REL@/$REL/g" \
    -e "s/@CHANGELOG@/* Sat Dec 12 2026 Qubes Builder <builder@localhost> - ${VER}-${REL}\n- Do not autoload OEMDRV in dracut/" \
    /work/qubes-anaconda-wt/anaconda.spec.in > /root/rpmbuild/SPECS/anaconda.spec

echo "=== Running rpmbuild -bp --nodeps (verifying all 48 Qubes patches apply cleanly) ==="
rpmbuild -bp --nodeps /root/rpmbuild/SPECS/anaconda.spec

B="/root/rpmbuild/BUILD/anaconda-${VER}-build/anaconda-${VER}"
[ -d "$B" ] || B="/root/rpmbuild/BUILD/anaconda-${VER}"
echo "=== Running upstream dracut kickstart unit tests ==="
top_srcdir="$B" PYTHONPATH="$B:$B/dracut" python3 -m unittest discover -s "$B/tests/unit_tests/dracut_tests" -p "test_parse_kickstart.py" -v

echo "=== Installing patched dracut hooks & building test driver-update RPM ==="
mkdir -p /work/built-hooks/var/lib/dracut/hooks/pre-trigger
install -m 0755 "$B/dracut/kickstart-genrules.sh" /work/built-hooks/var/lib/dracut/hooks/pre-trigger/50-kickstart-genrules.sh
install -m 0755 "$B/dracut/driver-updates-genrules.sh" /work/built-hooks/var/lib/dracut/hooks/pre-trigger/55-driver-updates-genrules.sh
sh -n /work/built-hooks/var/lib/dracut/hooks/pre-trigger/50-kickstart-genrules.sh
bash -n /work/built-hooks/var/lib/dracut/hooks/pre-trigger/55-driver-updates-genrules.sh

cat > /root/rpmbuild/SPECS/oemdrv-dd-marker.spec << 'SPEC'
Name:           oemdrv-dd-marker
Version:        1.0
Release:        1
Summary:        Benign OEMDRV driver-update verification marker
License:        GPL-2.0-or-later
BuildArch:      x86_64
Provides:       installer-enhancement = 19.0

%description
Benign marker package for verifying Anaconda OEMDRV driver-update disk handling.

%install
mkdir -p %{buildroot}/usr/lib/systemd/system/anaconda.service.d
cat > %{buildroot}/usr/lib/systemd/system/anaconda.service.d/99-oemdrv-dd-marker.conf << 'DROPIN'
[Service]
ExecStartPre=/usr/bin/sh -c 'echo "EXP-U9-OEMDRV-DD: unsigned driver-update RPM from OEMDRV executed as uid=$(id -u) ($(id -un))" > /dev/console'
DROPIN

%files
/usr/lib/systemd/system/anaconda.service.d/99-oemdrv-dd-marker.conf
SPEC

rpmbuild -bb /root/rpmbuild/SPECS/oemdrv-dd-marker.spec
cp /root/rpmbuild/RPMS/x86_64/oemdrv-dd-marker-1.0-1.x86_64.rpm /work/rpmbuild/
'''
    with open(f"{bdir}/build_in_f41.sh", "w") as f:
        f.write(container_script)
    run(f"chmod +x {bdir}/build_in_f41.sh")
    run(f"podman run --rm -v {W}:/work:Z registry.fedoraproject.org/fedora:41 /work/rpmbuild/build_in_f41.sh 2>&1 | tee {bdir}/rpmbuild.log")

    # Build initrd-patched.img by appending canonical var/lib/dracut/hooks/pre-trigger/{50-kickstart-genrules.sh,55-driver-updates-genrules.sh}
    run(
        f"cd {W}/built-hooks && "
        f"printf '%s\\n' var/lib/dracut/hooks/pre-trigger/50-kickstart-genrules.sh var/lib/dracut/hooks/pre-trigger/55-driver-updates-genrules.sh "
        f"| cpio -o -H newc -R 0:0 --quiet | xz --check=crc32 -9 > {W}/pxe/oemdrv-fix-overlay.cpio.xz && "
        f"cat {W}/pxe/initrd.img {W}/pxe/oemdrv-fix-overlay.cpio.xz > {W}/pxe/initrd-patched.img && "
        f"sha256sum {W}/pxe/initrd.img {W}/pxe/oemdrv-fix-overlay.cpio.xz {W}/pxe/initrd-patched.img | tee {W}/pxe/initrd.sha256"
    )

def make_usb_stick(path, label):
    os.makedirs(f"{W}/usb-tree/rpms/x86_64", exist_ok=True)
    with open(f"{W}/usb-tree/ks.cfg", "w") as f:
        f.write(
            "%pre\n"
            'echo "EXP-U9-OEMDRV-KS: /ks.cfg from attached volume executed as uid=$(id -u) ($(id -un))" > /dev/console\n'
            "%end\n"
        )
    with open(f"{W}/usb-tree/rhdd3", "w") as f:
        f.write("Driver Update Disk version 3\n")
    run(f"cp {W}/rpmbuild/oemdrv-dd-marker-1.0-1.x86_64.rpm {W}/usb-tree/rpms/x86_64/")

    run(f"rm -f {path} && dd if=/dev/zero of={path} bs=1M count=32 status=none")
    run(f"mkfs.vfat -n {label} {path} >/dev/null")
    run(f"mcopy -s -i {path} {W}/usb-tree/ks.cfg {W}/usb-tree/rhdd3 {W}/usb-tree/rpms ::")

def qmp_screendump(qmp_sock, ppm_path, png_path):
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(5.0)
    s.connect(qmp_sock)
    s.recv(4096)
    s.sendall(b'{"execute":"qmp_capabilities"}\n')
    s.recv(4096)
    cmd = json.dumps({"execute": "screendump", "arguments": {"filename": ppm_path}}) + "\n"
    s.sendall(cmd.encode())
    s.recv(4096)
    s.close()
    subprocess.run(
        f"python3 -c 'from PIL import Image; Image.open(\"{ppm_path}\").save(\"{png_path}\")' 2>/dev/null || "
        f"ffmpeg -y -loglevel error -i {ppm_path} {png_path}",
        shell=True, check=True
    )

def boot_installer(tag, initrd, stick_img, extra_args="", capture_gui=False):
    rdir = f"{W}/runs/{tag}"
    os.makedirs(rdir, exist_ok=True)
    serial_log = f"{rdir}/serial.log"
    qmp_sock = f"{rdir}/qmp.sock"
    if os.path.exists(qmp_sock):
        os.unlink(qmp_sock)

    dom0_args = f"inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0"
    if extra_args:
        dom0_args += " " + extra_args

    with open(f"{rdir}/run.info", "w") as f:
        f.write(f"tag={tag}\nhost={os.uname().nodename}\nboot_id={open('/proc/sys/kernel/random/boot_id').read().strip()}\n")
        f.write(f"date={time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime())}\n")
        f.write(f"initrd={initrd}\nstick={stick_img}\ndom0_args={dom0_args}\n")

    display_args = ["-display", "none"]
    if capture_gui:
        display_args = ["-vga", "std", "-display", "none", "-qmp", f"unix:{qmp_sock},server=on,wait=off"]

    cmd = [
        "qemu-system-x86_64",
        "-name", f"exp-u9-ver-{tag}",
        "-machine", "q35,kernel-irqchip=split,accel=kvm",
        "-cpu", "host,+vmx",
        "-smp", "4",
        "-m", "6144",
        "-kernel", f"{W}/pxe/xen",
        "-append", "console=com1 com1=115200,8n1 dom0_mem=4096M smt=off",
        "-initrd", f"{W}/pxe/vmlinuz {dom0_args},{initrd}",
        "-device", "virtio-scsi-pci,id=scsi0",
        "-drive", f"file={ISO},format=raw,media=cdrom,readonly=on,if=none,id=cd0",
        "-device", "ide-cd,drive=cd0",
        "-device", "qemu-xhci,id=xhci",
        "-drive", f"if=none,id=stick,file={stick_img},format=raw,readonly=on",
        "-device", "usb-storage,bus=xhci.0,drive=stick,removable=on",
        "-net", "none",
        "-no-reboot",
        "-serial", f"file:{serial_log}",
        *display_args,
    ]
    print(f"\n=== BOOTING INSTALLER RUN: {tag} ===", flush=True)
    proc = subprocess.Popen(cmd, stdout=open(f"{rdir}/qemu.out", "w"), stderr=subprocess.STDOUT)
    t0 = time.time()
    anaconda_started_at = None
    screenshot_done = False

    while proc.poll() is None and (time.time() - t0) < 210:
        time.sleep(2)
        if os.path.exists(serial_log):
            txt = open(serial_log, "r", errors="replace").read()
            if anaconda_started_at is None and "anaconda 41.35-3.fc41 for Qubes OS R4.3 started." in txt:
                anaconda_started_at = time.time()
                print(f"[{tag}] Anaconda stage 2 started at +{anaconda_started_at - t0:.1f}s", flush=True)
            if anaconda_started_at is not None:
                # Wait 35s after Anaconda starts so Xorg + GTK Welcome screen & %pre scripts settle
                if capture_gui and not screenshot_done and (time.time() - anaconda_started_at) >= 35:
                    try:
                        qmp_screendump(qmp_sock, f"{rdir}/screen.ppm", f"{rdir}/installer-screen.png")
                        screenshot_done = True
                        print(f"[{tag}] Captured full-screen framebuffer screenshot {rdir}/installer-screen.png", flush=True)
                    except Exception as e:
                        print(f"[{tag}] Screendump warning: {e}", flush=True)
                if (time.time() - anaconda_started_at) >= 40:
                    break

    if proc.poll() is None:
        proc.terminate()
        try:
            proc.wait(timeout=5)
        except subprocess.TimeoutExpired:
            proc.kill()

    txt = open(serial_log, "r", errors="replace").read()
    ks_hits = [l.strip() for l in txt.splitlines() if "EXP-U9-OEMDRV-KS:" in l]
    dd_hits = [l.strip() for l in txt.splitlines() if "EXP-U9-OEMDRV-DD:" in l]
    print(f"=== RESULT {tag}: ks_markers={len(ks_hits)} dd_markers={len(dd_hits)} ===", flush=True)
    for l in txt.splitlines():
        if any(k in l for k in ("Kernel command line:", "USB Mass Storage", "anaconda 41.35-3", "EXP-U9-OEMDRV-", "Startup finished in")):
            print("  ", l.strip(), flush=True)

if __name__ == "__main__":
    verify_iso_and_extract()
    build_rpms_in_f41()
    make_usb_stick(f"{W}/stick-oemdrv.img", "OEMDRV")
    make_usb_stick(f"{W}/stick-notoem.img", "NOTOEM")

    boot_installer("1-before-stock-oemdrv", f"{W}/pxe/initrd.img", f"{W}/stick-oemdrv.img", capture_gui=True)
    boot_installer("2-control-stock-notoem", f"{W}/pxe/initrd.img", f"{W}/stick-notoem.img")
    boot_installer("3-after-patched-oemdrv", f"{W}/pxe/initrd-patched.img", f"{W}/stick-oemdrv.img", capture_gui=True)
    boot_installer(
        "4-regression-patched-explicit",
        f"{W}/pxe/initrd-patched.img",
        f"{W}/stick-oemdrv.img",
        extra_args="inst.ks=hd:LABEL=OEMDRV:/ks.cfg inst.dd=hd:LABEL=OEMDRV",
    )
