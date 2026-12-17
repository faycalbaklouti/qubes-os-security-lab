#!/bin/bash
set -euo pipefail
VM=/srv/qubes-lab/runs/completion-20261212/EXP-U70-ver/vm
TAG=${1:-stock}
cd "$VM"
if [ -f qemu.pid ] && kill -0 "$(cat qemu.pid)" 2>/dev/null; then
	echo "qemu already running pid $(cat qemu.pid)"
	exit 1
fi
rm -f serial.log
qemu-system-x86_64 -name exp-u70-ver-xen -machine q35,accel=kvm -cpu host -smp 4 -m 8192 \
	-kernel xen-4.19.6-9.elf \
	-append "dom0_mem=6144M,max:6144M dom0_max_vcpus=2 console=com1 com1=115200,8n1 loglvl=all guest_loglvl=all" \
	-initrd "dom0-bzImage-$TAG console=hvc0 earlyprintk=xen root=/dev/sda rw init=/sbin/ver-init loglevel=7 slub_debug=FZPU" \
	-drive file=rootfs.img,if=none,id=d0,format=raw -device ahci,id=ahci -device ide-hd,drive=d0,bus=ahci.0 \
	-netdev user,id=n0,hostfwd=tcp:127.0.0.1:22271-:22 -device e1000,netdev=n0 \
	-chardev file,id=ser0,path=serial.log -serial chardev:ser0 \
	-display none -no-reboot -daemonize -pidfile qemu.pid
echo "started qemu pid=$(cat qemu.pid) tag=$TAG"
for i in $(seq 1 90); do
	if ssh -i "$VM/lab_key" -p 22271 -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=2 <email> 'true' 2>/dev/null; then
		echo "ssh ready after ${i}s"
		exit 0
	fi
	sleep 1
done
echo "ssh timeout; serial tail:"
tail -40 serial.log
exit 1
