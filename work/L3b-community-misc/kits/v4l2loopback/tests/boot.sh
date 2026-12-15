#!/bin/bash
# One fresh QEMU/KVM boot per variant:test. Guest kernel = AWS host kernel 7.0.0-1018-aws (CONFIG_HARDENED_USERCOPY=y), not a Qubes kernel.
L=/srv/qubes-lab/runs/completion-20261212/L3b-community-misc; K=$L/work/vmlinuz
for job in "$@"; do v=${job%%:*}; t=${job#*:}; log=$L/kits/v4l2loopback/logs/$t-$v.log
  timeout 300 qemu-system-x86_64 -machine q35,accel=kvm -cpu host -smp 2 -m 1024 -nodefaults -display none -no-reboot \
    -serial "file:$log" -kernel "$K" -initrd $L/work/initrd.gz -append "console=ttyS0 rdinit=/init panic=-1 v4l2v=$v v4l2t=$t" >/dev/null 2>&1
  echo "$t $v rc=$? $(grep -E "^POC|kernel-reports=" $log | tr "\n" " ")"; done
