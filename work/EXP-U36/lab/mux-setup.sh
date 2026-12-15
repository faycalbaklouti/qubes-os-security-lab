#!/bin/bash
set -u
L=u36
D=/srv/e2e/$L/vm/mux; mkdir -p $D; chmod 700 $D
[ -f $D/id_ed25519 ] || ssh-keygen -q -t ed25519 -N "" -C "$(hostname)-$L-mux" -f $D/id_ed25519
sed -e "s|/srv/e2e/u34/|/srv/e2e/$L/|g" -e "s|proxy.sh u34|proxy.sh $L|" /srv/e2e/u34/vm/mux/ssh_config > $D/ssh_config
cp /srv/e2e/u34/vm/mux/known_hosts $D/known_hosts
PUB=$(cat $D/id_ed25519.pub)
/srv/e2e/scripts/dom0-exec-locked.sh $L "grep -q '$L-mux' /root/.ssh/authorized_keys || echo '$PUB' >> /root/.ssh/authorized_keys; wc -l /root/.ssh/authorized_keys" 60
systemctl --user start dom0-mux@$L
sleep 8
systemctl --user is-active dom0-mux@$L
timeout 120 ssh -F $D/ssh_config dom0 'cat /proc/sys/kernel/random/boot_id; hostname; uptime'
