#!/bin/bash
# EXP-U28-ver: private nested Qubes OS 4.3.2 lab "u28v" (ISSUE-FIX-RULES.md section 3 recipe)
set -u
LAB=u28v
DIR=/srv/e2e/$LAB; VM=$DIR/vm
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) start=$(date -u +%FT%TZ) load=$(cat /proc/loadavg)"
mkdir -p $VM/mux
[ -f $VM/$LAB.qcow2 ] || qemu-img create -q -f qcow2 -b /srv/e2e/base/base-20261212.qcow2 -F qcow2 $VM/$LAB.qcow2
cat /srv/e2e/base/base.sha256
LAB_SMP=6 LAB_MEM=16384 BOOT_TIMEOUT=1800 /srv/e2e/scripts/boot-lab.sh $LAB
rc=$?
echo "boot rc=$rc $(date -u +%FT%TZ)"
[ $rc = 0 ] || exit $rc
PUBKEY=$(cat /srv/e2e/lab1/vm/mux/id_ed25519.pub)
python3 /srv/e2e/scripts/dom0-exec.py $VM/hvc1.sock "mkdir -p -m 700 /root/.ssh && echo '$PUBKEY' >> /root/.ssh/authorized_keys && chmod 600 /root/.ssh/authorized_keys && systemctl start sshd; systemctl is-active sshd; cat /proc/sys/kernel/random/boot_id" 120
sed -e "s#/srv/e2e/lab1/#/srv/e2e/$LAB/#g" -e "s#proxy.sh lab1#proxy.sh $LAB#" /srv/e2e/lab1/vm/mux/ssh_config | sed -e "s#IdentityFile /srv/e2e/$LAB/vm/mux/id_ed25519#IdentityFile /srv/e2e/lab1/vm/mux/id_ed25519#" > $VM/mux/ssh_config
cp /srv/e2e/lab1/vm/mux/known_hosts $VM/mux/known_hosts
systemctl --user start dom0-mux@$LAB
sleep 20
systemctl --user is-active dom0-mux@$LAB
tail -5 $VM/mux/master.log
timeout 300 ssh -F $VM/mux/ssh_config dom0 'echo DOM0_SSH_OK; hostname; cat /proc/sys/kernel/random/boot_id; date -u +%FT%TZ'
echo "ssh rc=$?"
