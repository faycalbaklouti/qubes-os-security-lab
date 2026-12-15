#!/bin/bash
D=/srv/qubes-lab/runs/completion-20261212/EXP-U3-ver/vm
cd $D
exec qemu-system-x86_64 -name expu3ver-ovmf -machine q35,accel=kvm -cpu host -smp 4 -m 6144 \
 -drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd \
 -drive if=pflash,format=raw,file=$D/vars.fd \
 -drive file=$D/root.qcow2,if=none,id=d0,format=qcow2 -device ide-hd,drive=d0,bus=ide.0 \
 -drive file=$D/esp.qcow2,if=none,id=d1,format=qcow2 -device ide-hd,drive=d1,bus=ide.1 \
 -drive file=$D/seed.iso,if=none,id=d2,format=raw,readonly=on -device ide-cd,drive=d2,bus=ide.2 \
 -netdev user,id=n0,hostfwd=tcp:127.0.0.1:22937-:22 -device e1000e,netdev=n0 \
 -display none -serial file:$D/serial.log -monitor unix:$D/mon.sock,server,nowait -pidfile $D/qemu.pid -daemonize
