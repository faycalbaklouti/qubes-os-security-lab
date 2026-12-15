#!/bin/sh
L=/srv/qubes-lab/runs/completion-20261212/L7-e2e-windows
cd $L/buildvm
EWDK=""
[ -n "$WITH_EWDK" ] && EWDK="-drive file=$L/builddeps/ewdk.iso,media=cdrom,readonly=on,if=none,id=cd2 -device ide-cd,drive=cd2,bus=ide.3"
exec qemu-system-x86_64 -name e2e-l7-winbuild -machine q35,accel=kvm -cpu host -smp 6 -m 8192 \
  -drive file=build-c.qcow2,if=none,id=hd0,cache=unsafe,discard=unmap -device ide-hd,drive=hd0,bus=ide.0,bootindex=1 \
  -drive file=$L/iso/win11-26h2-enterprise-eval-en-us.iso,media=cdrom,readonly=on,if=none,id=cd0 -device ide-cd,drive=cd0,bus=ide.1,bootindex=2 \
  -drive file=answers.iso,media=cdrom,readonly=on,if=none,id=cd1 -device ide-cd,drive=cd1,bus=ide.2 \
  $EWDK \
  -netdev user,id=n0,hostfwd=tcp:127.0.0.1:22470-:22 -device e1000e,netdev=n0 \
  -vnc 127.0.0.1:47 -qmp unix:$L/buildvm/qmp.sock,server,nowait -usb -device usb-tablet \
  -daemonize -pidfile $L/buildvm/qemu.pid -D $L/buildvm/qemu.log
