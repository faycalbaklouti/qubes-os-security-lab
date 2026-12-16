#!/bin/bash
# Windows 11 VM with nested VT-x for the Whonix-Installer#5 re-run (from L7b winvm.sh)
set -e
B=/srv/qubes-lab/runs/completion-20261212/L7-e2e-windows
V=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-Whonix-Whonix-Installer/e2e/vm
mkdir -p $V; cd $V
[ -f answers.iso ] || cp $B/buildvm/answers.iso $B/buildvm/win-build.key $V/
chmod 600 win-build.key
[ -f c.qcow2 ] || qemu-img create -q -f qcow2 c.qcow2 80G
exec nice -n 5 qemu-system-x86_64 -name e2e-rv3wi-win -machine q35,accel=kvm -cpu host,+vmx -smp 4 -m 6144 \
  -drive file=c.qcow2,if=none,id=hd0,cache=unsafe,discard=unmap -device ide-hd,drive=hd0,bus=ide.0,bootindex=1 \
  -drive file=$B/iso/win11-26h2-enterprise-eval-en-us.iso,media=cdrom,readonly=on,if=none,id=cd0 -device ide-cd,drive=cd0,bus=ide.1,bootindex=2 \
  -drive file=answers.iso,media=cdrom,readonly=on,if=none,id=cd1 -device ide-cd,drive=cd1,bus=ide.2 \
  -netdev user,id=n0,hostfwd=tcp:127.0.0.1:22491-:22 -device e1000e,netdev=n0 \
  -vnc 127.0.0.1:61 -qmp unix:$V/qmp.sock,server,nowait -usb -device usb-tablet \
  -daemonize -pidfile $V/qemu.pid -D $V/qemu.log
