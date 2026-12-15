#!/bin/bash
# EXP-U27-ver: dom0 access for lab u27v on aws3 (own SSH master over the lab's virtio-serial port; lab1's mux key as in ISSUE-FIX-RULES section 3)
set -u
LAB=u27v; VM=/srv/e2e/$LAB/vm; D=$VM/mux
LOG=/srv/qubes-lab/runs/EXP-U27-ver/logs/setup-access.log
exec >> $LOG 2>&1
echo "== $(date -u +%FT%TZ) L0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
tail -3 /srv/qubes-lab/runs/EXP-U27-ver/logs/boot-lab.log
mkdir -p -m 700 $D
cp -p /srv/e2e/lab1/vm/mux/id_ed25519 /srv/e2e/lab1/vm/mux/id_ed25519.pub /srv/e2e/lab1/vm/mux/known_hosts $D/
# same config as lab1, with my lab's paths and a keepalive budget of 60 x 30 s so that an S3 sleep of several minutes does not end the master
sed "s#/srv/e2e/lab1/#/srv/e2e/$LAB/#g; s#proxy.sh lab1#proxy.sh $LAB#; s#ServerAliveCountMax 10#ServerAliveCountMax 60#" /srv/e2e/lab1/vm/mux/ssh_config > $D/ssh_config
chmod 600 $D/ssh_config; grep -c "ServerAliveCountMax 60" $D/ssh_config
PUBKEY=$(cat $D/id_ed25519.pub)
python3 /srv/e2e/scripts/dom0-exec.py $VM/hvc1.sock "mkdir -p -m 700 /root/.ssh && grep -qF '$PUBKEY' /root/.ssh/authorized_keys 2>/dev/null || echo '$PUBKEY' >> /root/.ssh/authorized_keys; chmod 600 /root/.ssh/authorized_keys; systemctl start sshd; systemctl is-active sshd" 90
printf '#!/bin/bash\n# root shell in lab u27v dom0 (any number of sessions, through the u27v mux master)\nexec ssh -F /srv/e2e/u27v/vm/mux/ssh_config dom0 "$@"\n' > /srv/e2e/$LAB/d0
chmod 755 /srv/e2e/$LAB/d0
systemctl --user start dom0-mux@$LAB
sleep 8
systemctl --user is-active dom0-mux@$LAB
tail -3 $D/master.log
timeout 120 /srv/e2e/$LAB/d0 'hostname; cat /proc/sys/kernel/random/boot_id; date -u +%FT%TZ; uptime' < /dev/null
echo "SETUP_RC=$?"
