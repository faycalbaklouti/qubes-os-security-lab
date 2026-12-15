#!/bin/sh
# Build VM for RESUBMIT-CODE-core-agent-windows: copy-on-write overlay on the image of EXP-U33-F01-FABLE (never written to).
L=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-agent-windows
B=/srv/qubes-lab/runs/completion-20261212
cd $L/buildvm || exit 1
[ -f overlay.qcow2 ] || qemu-img create -q -f qcow2 -F qcow2 -b $B/EXP-U33-F01-FABLE/buildvm/build-c.qcow2 overlay.qcow2
exec qemu-system-x86_64 -name e2e-rcaw-winbuild -machine q35,accel=kvm -cpu host -smp 6 -m 8192 \
  -drive file=overlay.qcow2,if=none,id=hd0,cache=unsafe,discard=unmap -device ide-hd,drive=hd0,bus=ide.0,bootindex=1 \
  -drive file=$B/L7-e2e-windows/builddeps/ewdk.iso,media=cdrom,readonly=on,if=none,id=cd2 -device ide-cd,drive=cd2,bus=ide.3 \
  -netdev user,id=n0,restrict=on,hostfwd=tcp:127.0.0.1:22449-:22 -device e1000e,netdev=n0 \
  -vnc 127.0.0.1:49 -qmp unix:$L/buildvm/qmp.sock,server,nowait -usb -device usb-tablet \
  -daemonize -pidfile $L/buildvm/qemu.pid -D $L/buildvm/qemu.log
