#!/bin/bash
set -u
LAB=u26; DIR=/srv/e2e/$LAB; VM=$DIR/vm
W=/srv/qubes-lab/runs/completion-20261212/EXP-U26
mkdir -p $VM $W/lab
echo "start $(date -u +%FT%TZ) host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm=$(cat /sys/kernel/mm/ksm/run)"
[ -f $VM/$LAB.qcow2 ] || qemu-img create -q -f qcow2 -b /srv/e2e/base/base-20261212.qcow2 -F qcow2 $VM/$LAB.qcow2
LAB_SMP=6 LAB_MEM=12288 /srv/e2e/scripts/boot-lab.sh $LAB
echo "boot-lab rc=$? $(date -u +%FT%TZ)"
PUBKEY=$(cat /srv/e2e/lab1/vm/mux/id_ed25519.pub)
python3 /srv/e2e/scripts/dom0-exec.py $VM/hvc1.sock "mkdir -p -m 700 /root/.ssh && echo '$PUBKEY' >> /root/.ssh/authorized_keys && chmod 600 /root/.ssh/authorized_keys && systemctl start sshd" 60
echo "sshd setup rc=$? $(date -u +%FT%TZ)"
