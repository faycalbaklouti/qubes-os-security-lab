#!/usr/bin/env python3
"""Build a USB stick image holding one unsigned ISO whose initrd has a '../../bin/lock_chip.sh' entry.

Same construction as the linuxboot/heads#2280 proof (build_media.py, case 5), reduced to this one ISO.
Usage: make_cpio_usb.py <Heads bzImage> <output usb image>
"""
import gzip
import os
import shutil
import subprocess
import sys
import tempfile

bzimage, usb_img = sys.argv[1], sys.argv[2]


def newc(entries):
    out = bytearray()
    for ino, (name, mode, data) in enumerate(entries, start=10):
        nb = name.encode() + b"\0"
        hdr = b"070701" + b"".join(f"{v:08x}".encode() for v in
                                   (ino, mode, 0, 0, 1, 0x7FFFFFFF, len(data), 0, 0, 0, 0, len(nb), 0))
        out += hdr + nb
        out += b"\0" * (-len(out) % 4) + data
        out += b"\0" * (-len(out) % 4)
    tr = b"TRAILER!!!\0"
    out += b"070701" + b"00000000" * 11 + f"{len(tr):08x}".encode() + b"00000000" + tr
    out += b"\0" * (-len(out) % 4)
    return bytes(out)


cpio = newc([
    ("lib", 0o040755, b""),
    ("lib/modules", 0o040755, b""),
    ("lib/modules/6.1.8", 0o040755, b""),
    ("lib/modules/6.1.8/ext4.ko", 0o100644, b"DUMMY_EXT4_KO"),
    ("../../bin/lock_chip.sh", 0o100755, b"#!/bin/bash\necho EXP-U48: lock_chip.sh replaced by the ISO initrd, SPI flash left unlocked\n"),
    ("init", 0o100755, b"#!/bin/sh\n# iso-scan/filename\n"),
])
work = tempfile.mkdtemp(prefix="u48cpio-")
iso_tree = os.path.join(work, "iso")
media = os.path.join(work, "media")
os.makedirs(os.path.join(iso_tree, "boot/grub"))
os.makedirs(media)
shutil.copy2(bzimage, os.path.join(iso_tree, "boot/vmlinuz"))
with open(os.path.join(iso_tree, "boot/initrd.img"), "wb") as f:
    f.write(gzip.compress(cpio))
with open(os.path.join(iso_tree, "boot/grub/grub.cfg"), "w") as f:
    f.write("menuentry 'Live ISO' {\n    linux /boot/vmlinuz console=ttyS0\n    initrd /boot/initrd.img\n}\n")
iso = os.path.join(media, "live-unsigned.iso")
subprocess.run(["xorriso", "-as", "mkisofs", "-quiet", "-R", "-J", "-V", "LIVE_ISO", "-o", iso, iso_tree], check=True)
if os.path.exists(usb_img):
    os.unlink(usb_img)
subprocess.run(["truncate", "-s", "64M", usb_img], check=True)
subprocess.run(["/sbin/mkfs.ext4", "-q", "-F", "-L", "USBISO", "-d", media, usb_img], check=True)
print("iso sha256:", subprocess.run(["sha256sum", iso], capture_output=True, text=True).stdout.split()[0])
print("usb image:", usb_img)
shutil.rmtree(work)
