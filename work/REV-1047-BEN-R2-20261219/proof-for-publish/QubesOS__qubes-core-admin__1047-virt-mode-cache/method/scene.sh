#!/bin/bash
# REV-1047-BEN-R2, R4.4 lab: small block scene (run as root in dom0): three loop devices in sys-net, one test qube.
set -u
TPL=$(qubes-prefs default_template); echo "template $TPL boot_id=$(cat /proc/sys/kernel/random/boot_id)"
qvm-check -q e2e-r2-f1 2>/dev/null || qvm-create --class AppVM --template "$TPL" --label gray --property netvm= e2e-r2-f1
qvm-start --skip-if-running e2e-r2-f1; echo "start rc=$?"
qvm-run -u root -p sys-net 'for i in 1 2 3; do [ -f /root/blk$i.img ] || truncate -s 32M /root/blk$i.img; losetup -j /root/blk$i.img | grep -q . || losetup -f --show /root/blk$i.img; done'
sleep 5
qvm-block ls
qvm-block attach e2e-r2-f1 sys-net:loop0 2>/dev/null; qvm-block ls sys-net
qvm-ls --running --raw-list | tr '\n' ' '; echo
