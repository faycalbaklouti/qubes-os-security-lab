#!/bin/bash
set -eu
LAB=exp-u14-ver-1; DIR=/srv/e2e/$LAB; VM=$DIR/vm
echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
[ -f $VM/$LAB.qcow2 ] || qemu-img create -q -f qcow2 -b /srv/e2e/base/base-20261212.qcow2 -F qcow2 $VM/$LAB.qcow2
LAB_SMP=6 LAB_MEM=14336 /srv/e2e/scripts/boot-lab.sh $LAB
PUBKEY=$(cat /srv/e2e/lab1/vm/mux/id_ed25519.pub)
python3 /srv/e2e/scripts/dom0-exec.py $VM/hvc1.sock "mkdir -p -m 700 /root/.ssh && echo '$PUBKEY' >> /root/.ssh/authorized_keys && chmod 600 /root/.ssh/authorized_keys && systemctl start sshd" 60
echo "BOOT_DONE $(date -u +%FT%TZ)"
