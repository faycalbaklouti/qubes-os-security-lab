#!/bin/bash
set -u
L=u36f
D=/srv/e2e/$L/vm/mux; mkdir -p $D; chmod 700 $D
[ -f $D/id_ed25519 ] || ssh-keygen -q -t ed25519 -N "" -C "$L-mux" -f $D/id_ed25519
sed -e "s|/srv/e2e/u34/|/srv/e2e/$L/|g" -e "s|proxy.sh u34|proxy.sh $L|" /srv/e2e/$L/ssh_config.u34 > $D/ssh_config
chmod 600 $D/ssh_config
cp /srv/e2e/$L/known_hosts.r44dev $D/known_hosts
PUB=$(cat $D/id_ed25519.pub)
/srv/e2e/scripts/dom0-exec-locked.sh $L "mkdir -p -m 700 /root/.ssh; grep -q '$L-mux' /root/.ssh/authorized_keys 2>/dev/null || echo '$PUB' >> /root/.ssh/authorized_keys; chmod 600 /root/.ssh/authorized_keys; wc -l /root/.ssh/authorized_keys; systemctl is-active sshd; cat /proc/sys/kernel/random/boot_id" 60
export XDG_RUNTIME_DIR=/run/user/$(id -u)
systemctl --user start dom0-mux@$L
sleep 8
systemctl --user is-active dom0-mux@$L
timeout 120 ssh -F $D/ssh_config dom0 'cat /proc/sys/kernel/random/boot_id; hostname; uptime'
