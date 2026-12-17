#!/bin/bash
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
for p in 406549 406550 406582 406583; do kill $p 2>/dev/null && echo "killed $p"; done
sleep 3
ps -eo pid,etimes,args | grep -E "[q]emu-system" | grep -v qubes-u72 | cut -c1-120
rm -f $V/runs/B2-shipped-release-ctl-offset0/boot.iso; rm -rf $V/runs/B2-shipped-release-ctl-offset0/iso
ls -la /srv/qubes-lab/runs/completion-20261212/EXP-U67/nested/ | head; ls /srv/qubes-lab/runs/completion-20261212/EXP-U67/nested/initramfs/bin 2>&1 | head; ls /srv/qubes-lab/runs/completion-20261212/EXP-U67/nested/initramfs/tests 2>&1 | head
ls -la /srv/qubes-lab/runs/completion-20261212/EXP-U67/nested/initramfs.cpio.gz && zcat /srv/qubes-lab/runs/completion-20261212/EXP-U67/nested/initramfs.cpio.gz | cpio -it --quiet 2>/dev/null | grep -c -E "^bin/busybox$"
