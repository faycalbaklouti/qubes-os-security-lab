#!/usr/bin/env python3
"""Run the real kernel-xen-efi.install to add and remove a kernel.

Usage: efi_default_removed.py TREE

TREE holds qubes-core-admin-linux. The script runs with a scratch directory
instead of /boot, and with a stand-in for efibootmgr. A kernel is added, which
becomes the default entry of xen.cfg, and then removed before it was ever
booted. Exit code 1 means xen.cfg still names the removed kernel as the
default, 0 means it names the kernel that was there before.
"""
import os
import subprocess
import sys
import tempfile

tree = os.path.abspath(sys.argv[1])
script = os.path.join(
    tree, "qubes-core-admin-linux/system-config/kernel-xen-efi.install")
OLD = "6.12.1-1.qubes.fc41.x86_64"
NEW = "6.18.1-1.qubes.fc41.x86_64"
CONFIG = """[global]
default=%s

[%s]
options=loglvl=all
kernel=vmlinuz-%s root=/dev/mapper/qubes_dom0-root
ramdisk=initramfs-%s.img
""" % (OLD, OLD, OLD, OLD)

with tempfile.TemporaryDirectory() as work:
    efi = os.path.join(work, "boot/efi/EFI/qubes")
    bin_dir = os.path.join(work, "bin")
    os.makedirs(efi)
    os.makedirs(bin_dir)
    with open(os.path.join(efi, "xen.cfg"), "w") as out:
        out.write(CONFIG)
    for name in ("vmlinuz-" + NEW, "initramfs-%s.img" % NEW):
        with open(os.path.join(work, "boot", name), "w") as out:
            out.write("stub")
    with open(os.path.join(bin_dir, "efibootmgr"), "w") as out:
        out.write("#!/bin/sh\nexit 1\n")
    os.chmod(os.path.join(bin_dir, "efibootmgr"), 0o755)

    with open(script, encoding="utf-8") as src:
        text = src.read().replace("/boot/", work + "/boot/")
    patched = os.path.join(work, "kernel-xen-efi.install")
    with open(patched, "w", encoding="utf-8") as out:
        out.write(text)
    env = dict(os.environ, PATH=bin_dir + ":" + os.environ["PATH"])
    for command in ("add", "remove"):
        subprocess.run(["sh", patched, command, NEW], env=env, check=True)
    with open(os.path.join(efi, "xen.cfg")) as config:
        final = config.read()
    print(final, end="")
    if "default=" + NEW in final or "[%s]" % NEW in final:
        sys.exit(1)
    if "default=" + OLD not in final:
        sys.exit(2)
