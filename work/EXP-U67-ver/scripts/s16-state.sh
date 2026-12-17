#!/bin/bash
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
ps -eo pid,ppid,etimes,args | grep -E "[q]emu-system|[r]un_one.sh" | grep -v qubes-u72 | cut -c1-170
cd $V/lab
ls -la initramfs/init initramfs/bin/busybox 2>&1
head -c 40 initramfs/init | od -c | head -2
zcat initramfs.cpio.gz | cpio -it --quiet 2>/dev/null | grep -E "^(init|bin/busybox|tests/.*)$"
echo "entries in cpio: $(zcat initramfs.cpio.gz | cpio -it --quiet 2>/dev/null | wc -l) files in tree: $(cd initramfs && find . | wc -l)"
ls -la $V/runs
