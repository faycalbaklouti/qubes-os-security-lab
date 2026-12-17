#!/bin/bash
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
exec > >(tee $V/logs/16-cleanup.log) 2>&1
date -u +%FT%TZ; hostname; cat /proc/sys/kernel/random/boot_id
echo "qemu processes of this lane: $(ps -eo args | grep [q]emu-system | grep -c EXP-U67-ver)"
for d in $V/lab/initramfs $V/lab/initramfs-k7 $V/src; do [ -d $d ] && chmod -R u+w $d; done
rm -rf $V/src $V/lab/initramfs $V/lab/initramfs-k7
rm -f $V/lab/vmlinuz $V/lab/vmlinuz-k7 $V/shipped/xen-hypervisor-4.19.6-9.fc41.x86_64.rpm
rm -f $V/builds/x-dbg-y/xen-syms $V/builds/x-fix-n/xen-syms $V/builds/x-rel-n/xen-syms
for r in $V/runs/*; do rm -f $r/boot.iso $r/OVMF_VARS_4M.fd; rm -rf $r/iso; done
du -sh $V; ls $V
