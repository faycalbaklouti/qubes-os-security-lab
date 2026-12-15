#!/usr/bin/env python3
"""Build realistic USB test media for Heads QEMU board QA (linuxboot/heads#2280).

Creates usb_media.raw (ext4 image attached via QEMU xHCI usb-storage) containing:
  1. test-distro-pub.gpg / .asc: public key of our ephemeral test GPG signing key
  2. case1_grub_usb/: untrusted bootable USB grub.cfg (shell $(...) in title & linux line + clean entry)
  3. case2_bls_usb/: untrusted BLS grub.cfg (default_kernelopts with @) + loader/entries/hostile.conf
  4. Qubes$(id>pwn_iso_marker).iso + .sig: validly GPG-signed ISO renamed to carry $(...) in filename
  5. hostile-cpio.iso (unsigned): ISO with initrd.img containing ../../bin/lock_chip.sh cpio traversal
  6. clean-signed.iso + .sig: clean validly GPG-signed ISO with real bzImage + clean initrd.img (ext4.ko)
"""
import gzip
import os
import shutil
import subprocess

BASE = "<workdir>"
E2E = os.path.join(BASE, "heads-e2e")
MEDIA_SRC = os.path.join(E2E, "media-src")
BZIMAGE = os.path.join(BASE, "heads-stock/build/x86/qemu-coreboot-fbwhiptail-tpm2/bzImage")
GPGHOME = os.path.join(E2E, "gpghome")
USB_IMG = os.path.join(E2E, "usb_media.raw")

shutil.rmtree(MEDIA_SRC, ignore_errors=True)
shutil.rmtree(GPGHOME, ignore_errors=True)
os.makedirs(MEDIA_SRC)
os.makedirs(GPGHOME, mode=0o700)


def run(cmd, **kw):
    subprocess.run(cmd, check=True, **kw)


# 1. Generate ephemeral test GPG distro signing key
batch = (
    "%no-protection\n"
    "Key-Type: eddsa\n"
    "Key-Curve: ed25519\n"
    "Name-Real: Heads QA Test Distro Key\n"
    "Name-Email: heads-qa@example.invalid\n"
    "Expire-Date: 0\n"
    "%commit\n"
)
run(["gpg", "--homedir", GPGHOME, "--batch", "--gen-key"], input=batch.encode())
pub_gpg = os.path.join(MEDIA_SRC, "test-distro-pub.gpg")
run(["gpg", "--homedir", GPGHOME, "--export", "-o", pub_gpg])
run(["gpg", "--homedir", GPGHOME, "--armor", "--export", "-o", os.path.join(MEDIA_SRC, "test-distro-pub.asc")])


def make_newc_cpio(entries):
    out = bytearray()
    for name, mode, mtime, nlink, ino, data in entries:
        name_b = name.encode("ascii") + b"\x00"
        hdr = (
            b"070701"
            + f"{ino:08x}".encode()
            + f"{mode:08x}".encode()
            + f"{0:08x}".encode()
            + f"{0:08x}".encode()
            + f"{nlink:08x}".encode()
            + f"{mtime:08x}".encode()
            + f"{len(data):08x}".encode()
            + f"{0:08x}".encode()
            + f"{0:08x}".encode()
            + f"{0:08x}".encode()
            + f"{0:08x}".encode()
            + f"{len(name_b):08x}".encode()
            + f"{0:08x}".encode()
        )
        out.extend(hdr)
        out.extend(name_b)
        while len(out) % 4:
            out.append(0)
        out.extend(data)
        while len(out) % 4:
            out.append(0)
    tr = b"TRAILER!!!\x00"
    hdr = b"070701" + b"00000000" * 11 + f"{len(tr):08x}".encode() + b"00000000"
    out.extend(hdr)
    out.extend(tr)
    while len(out) % 4:
        out.append(0)
    return bytes(out)


# 2. Case 1: Untrusted USB grub.cfg (eval injection)
c1 = os.path.join(MEDIA_SRC, "case1_grub_usb")
os.makedirs(os.path.join(c1, "boot/grub"))
shutil.copy2(BZIMAGE, os.path.join(c1, "boot/vmlinuz"))
with open(os.path.join(c1, "boot/grub/grub.cfg"), "w") as f:
    f.write(
        "menuentry 'Clean Linux' {\n"
        "    linux /boot/vmlinuz root=/dev/sda1 ro\n"
        "}\n"
        "menuentry 'Install OS $(id>/tmp/pwn_grub_title)' {\n"
        "    linux /boot/vmlinuz root=/dev/sda1 $(id>/tmp/pwn_grub_append) ro\n"
        "}\n"
    )

# 3. Case 2: Untrusted USB BLS (eval + sed @)
c2 = os.path.join(MEDIA_SRC, "case2_bls_usb")
os.makedirs(os.path.join(c2, "boot/loader/entries"))
os.makedirs(os.path.join(c2, "boot/grub"))
shutil.copy2(BZIMAGE, os.path.join(c2, "boot/vmlinuz"))
with open(os.path.join(c2, "boot/grub/grub.cfg"), "w") as f:
    f.write(
        "set default_kernelopts='ro console=ttyS0 param@val'\n"
        "blscfg\n"
    )
with open(os.path.join(c2, "boot/loader/entries/hostile.conf"), "w") as f:
    f.write(
        "title Fedora $(id>/tmp/pwn_bls_title)\n"
        "linux /boot/vmlinuz\n"
        "options $kernelopts $(id>/tmp/pwn_bls_opt)\n"
    )

# Clean initramfs (gzipped cpio with ext4.ko and isoboot keyword)
clean_cpio = make_newc_cpio([
    ("lib", 0o040755, 1797000000, 2, 1, b""),
    ("lib/modules", 0o040755, 1797000000, 2, 2, b""),
    ("lib/modules/6.1.8", 0o040755, 1797000000, 2, 3, b""),
    ("lib/modules/6.1.8/ext4.ko", 0o100644, 1797000000, 1, 4, b"DUMMY_EXT4_KO"),
    ("init", 0o100755, 1797000000, 1, 5, b"#!/bin/sh\n# iso-scan/filename findiso\nexec /bin/sh\n"),
])
clean_initrd_gz = gzip.compress(clean_cpio)

# 4. Clean signed ISO (used both as clean-signed.iso and renamed to Qubes$(id>pwn_iso_marker).iso)
iso_clean_dir = os.path.join(E2E, "iso_clean_tree")
shutil.rmtree(iso_clean_dir, ignore_errors=True)
os.makedirs(os.path.join(iso_clean_dir, "boot/grub"))
shutil.copy2(BZIMAGE, os.path.join(iso_clean_dir, "boot/vmlinuz"))
with open(os.path.join(iso_clean_dir, "boot/initrd.img"), "wb") as f:
    f.write(clean_initrd_gz)
with open(os.path.join(iso_clean_dir, "boot/grub/grub.cfg"), "w") as f:
    f.write(
        "menuentry 'Clean Qubes-style Boot' {\n"
        '    linux /boot/vmlinuz console=ttyS0 acpi_osi="!Windows 2020" quiet\n'
        "    initrd /boot/initrd.img\n"
        "}\n"
    )

clean_iso = os.path.join(MEDIA_SRC, "clean-signed.iso")
run(["xorriso", "-as", "mkisofs", "-quiet", "-R", "-J", "-V", "HEADS_QA_CLEAN", "-o", clean_iso, iso_clean_dir])
run(["gpg", "--homedir", GPGHOME, "--batch", "--yes", "--detach-sign", "--output", clean_iso + ".sig", clean_iso])

# Copy clean-signed.iso + .sig to renamed filename carrying $(id>pwn_iso_marker)
renamed_name = "Qubes$(id>pwn_iso_marker).iso"
renamed_iso = os.path.join(MEDIA_SRC, renamed_name)
shutil.copy2(clean_iso, renamed_iso)
shutil.copy2(clean_iso + ".sig", renamed_iso + ".sig")
run(["gpg", "--homedir", GPGHOME, "--verify", renamed_iso + ".sig", renamed_iso])

# 5. Hostile cpio ISO (unsigned, for Test 4 cpio traversal AND Test 5 Restricted Boot unsigned ISO)
hostile_cpio = make_newc_cpio([
    ("lib", 0o040755, 0x7FFFFFFF, 2, 10, b""),
    ("lib/modules", 0o040755, 0x7FFFFFFF, 2, 11, b""),
    ("lib/modules/6.1.8", 0o040755, 0x7FFFFFFF, 2, 12, b""),
    ("lib/modules/6.1.8/ext4.ko", 0o100644, 0x7FFFFFFF, 1, 13, b"DUMMY_EXT4_KO"),
    ("../../bin/lock_chip.sh", 0o100755, 0x7FFFFFFF, 1, 14, b"#!/bin/bash\necho PWNED_BY_CPIO_TRAVERSAL\n"),
    ("init", 0o100755, 0x7FFFFFFF, 1, 15, b"#!/bin/sh\n# iso-scan/filename\n"),
])
hostile_initrd_gz = gzip.compress(hostile_cpio)

iso_cpio_dir = os.path.join(E2E, "iso_cpio_tree")
shutil.rmtree(iso_cpio_dir, ignore_errors=True)
os.makedirs(os.path.join(iso_cpio_dir, "boot/grub"))
shutil.copy2(BZIMAGE, os.path.join(iso_cpio_dir, "boot/vmlinuz"))
with open(os.path.join(iso_cpio_dir, "boot/initrd.img"), "wb") as f:
    f.write(hostile_initrd_gz)
with open(os.path.join(iso_cpio_dir, "boot/grub/grub.cfg"), "w") as f:
    f.write(
        "menuentry 'Hostile CPIO ISO' {\n"
        "    linux /boot/vmlinuz console=ttyS0\n"
        "    initrd /boot/initrd.img\n"
        "}\n"
    )

hostile_iso = os.path.join(MEDIA_SRC, "hostile-cpio.iso")
run(["xorriso", "-as", "mkisofs", "-quiet", "-R", "-J", "-V", "HEADS_QA_CPIO", "-o", hostile_iso, iso_cpio_dir])
with open(os.path.join(MEDIA_SRC, "hostile_initrd.cpio.gz"), "wb") as f:
    f.write(hostile_initrd_gz)

# 6. Build ext4 USB disk image with mkfs.ext4 -d (no root/loop needed)
if os.path.exists(USB_IMG):
    os.unlink(USB_IMG)
run(["truncate", "-s", "64M", USB_IMG])
run(["/sbin/mkfs.ext4", "-q", "-F", "-L", "HEADS_QA_USB", "-d", MEDIA_SRC, USB_IMG])
print("Built USB media:", USB_IMG)
for fn in sorted(os.listdir(MEDIA_SRC)):
    print(" ", fn)
