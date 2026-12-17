#!/bin/bash
set -euo pipefail
VM=/srv/qubes-lab/runs/completion-20261212/EXP-U70/vm
TAG=${TAG:-tip}
cd "$VM"
if [ -f qemu.pid ] && kill -0 "$(cat qemu.pid)" 2>/dev/null; then
	echo "already running pid $(cat qemu.pid)"
	exit 1
fi
rm -f serial.log
qemu-system-x86_64 -name exp-u70-xen -machine q35,accel=kvm -cpu host -smp 4 -m 8192 \
	-kernel xen-4.19.6-9.elf \
	-append "dom0_mem=6144M,max:6144M dom0_max_vcpus=2 console=com1 com1=115200,8n1 loglvl=all guest_loglvl=all" \
	-initrd "dom0-bzImage-$TAG console=hvc0 earlyprintk=xen root=/dev/sda rw init=/sbin/exp-init loglevel=7 slub_debug=FZPU" \
	-drive file=rootfs.img,if=none,id=d0,format=raw -device ahci,id=ahci -device ide-hd,drive=d0,bus=ahci.0 \
	-netdev user,id=n0,hostfwd=tcp:127.0.0.1:22270-:22 -device e1000,netdev=n0 \
	-chardev file,id=ser0,path=serial.log -serial chardev:ser0 \
	-display none -no-reboot -daemonize -pidfile qemu.pid
echo "started qemu pid $(cat qemu.pid) tag=$TAG"
