#!/bin/bash
# boot.sh: private nested Qubes OS 4.3.2 lab exp-u14-r2 for lane EXP-U14-VER-R2, a fresh overlay on the shared base
set -eu
LAB=exp-u14-r2; DIR=/srv/e2e/$LAB; VM=$DIR/vm
mkdir -p $VM $DIR/work/shots
echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
echo "loadavg: $(cat /proc/loadavg)  ksm run=$(cat /sys/kernel/mm/ksm/run)"
[ -f $VM/$LAB.qcow2 ] || qemu-img create -q -f qcow2 -b /srv/e2e/base/base-20261212.qcow2 -F qcow2 $VM/$LAB.qcow2
LAB_SMP=6 LAB_MEM=14336 /srv/e2e/scripts/boot-lab.sh $LAB
PUBKEY=$(cat /srv/e2e/lab1/vm/mux/id_ed25519.pub)
python3 /srv/e2e/scripts/dom0-exec.py $VM/hvc1.sock "mkdir -p -m 700 /root/.ssh && echo '$PUBKEY' >> /root/.ssh/authorized_keys && chmod 600 /root/.ssh/authorized_keys && systemctl start sshd" 60
echo "BOOT_DONE $(date -u +%FT%TZ)"
