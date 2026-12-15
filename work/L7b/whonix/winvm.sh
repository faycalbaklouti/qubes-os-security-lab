#!/bin/bash
# aws-winvm.sh: Windows 11 VM under KVM with nested VT-x for Whonix/Whonix-Installer#5 (lane L7b)
set -e
L=/srv/qubes-lab/runs/completion-20261212/L7b
B=/srv/qubes-lab/runs/completion-20261212/L7-e2e-windows
V=$L/whonix/vm
mkdir -p $V
cd $V
[ -f answers.iso ] || cp $B/buildvm/answers.iso $B/buildvm/win-build.key $V/
chmod 600 win-build.key
[ -f c.qcow2 ] || qemu-img create -f qcow2 c.qcow2 80G
exec nice -n 5 qemu-system-x86_64 -name e2e-l7b-whonixwin -machine q35,accel=kvm -cpu host,+vmx -smp 4 -m 6144 \
  -drive file=c.qcow2,if=none,id=hd0,cache=unsafe,discard=unmap -device ide-hd,drive=hd0,bus=ide.0,bootindex=1 \
  -drive file=$B/iso/win11-26h2-enterprise-eval-en-us.iso,media=cdrom,readonly=on,if=none,id=cd0 -device ide-cd,drive=cd0,bus=ide.1,bootindex=2 \
  -drive file=answers.iso,media=cdrom,readonly=on,if=none,id=cd1 -device ide-cd,drive=cd1,bus=ide.2 \
  -netdev user,id=n0,hostfwd=tcp:127.0.0.1:22477-:22 -device e1000e,netdev=n0 \
  -vnc 127.0.0.1:48 -qmp unix:$V/qmp.sock,server,nowait -usb -device usb-tablet \
  -daemonize -pidfile $V/qemu.pid -D $V/qemu.log
