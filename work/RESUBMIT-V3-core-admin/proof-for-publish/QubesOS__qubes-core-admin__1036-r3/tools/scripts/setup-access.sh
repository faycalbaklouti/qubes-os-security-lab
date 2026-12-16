#!/bin/bash
# RESUBMIT-V3-core-admin: dom0 access for the private lab lab-rv3ca on the lab host (own SSH master over the lab's
# virtio-serial port, lab2's mux key and host key as the earlier lane did; keepalive budget 60 x 30 s so an
# S3 sleep of several minutes does not end the master)
set -u
LAB=lab-rv3ca; DIR=/srv/e2e/$LAB; VM=$DIR/vm; D=$VM/mux; W=/srv/e2e/runs/RESUBMIT-V3-core-admin
exec >> $W/logs/setup-access.log 2>&1
echo "== $(date -u +%FT%TZ) L0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) KSM run=$(cat /sys/kernel/mm/ksm/run)"
mkdir -p -m 700 $D
cp -p /srv/e2e/lab2/vm/mux/id_ed25519 /srv/e2e/lab2/vm/mux/id_ed25519.pub /srv/e2e/lab2/vm/mux/known_hosts $D/
sed "s#/srv/e2e/lab2/#/srv/e2e/$LAB/#g; s#proxy.sh lab2#proxy.sh $LAB#; s#ServerAliveCountMax 10#ServerAliveCountMax 60#" /srv/e2e/lab2/vm/mux/ssh_config > $D/ssh_config; chmod 600 $D/ssh_config
echo "ssh_config lines naming $LAB: $(grep -c "$LAB" $D/ssh_config), ServerAliveCountMax: $(grep ServerAliveCountMax $D/ssh_config | tr -s ' ' | tr '\n' ' ')"
PUBKEY=$(cat $D/id_ed25519.pub)
python3 /srv/e2e/scripts/dom0-exec.py $VM/hvc1.sock "mkdir -p -m 700 /root/.ssh && grep -qF '$PUBKEY' /root/.ssh/authorized_keys 2>/dev/null || echo '$PUBKEY' >> /root/.ssh/authorized_keys; chmod 600 /root/.ssh/authorized_keys; systemctl start sshd; systemctl is-active sshd" 90
printf '#!/bin/bash\n# root shell in lab-rv3ca dom0 (any number of sessions, through the lab-rv3ca mux master)\nexec ssh -F /srv/e2e/lab-rv3ca/vm/mux/ssh_config dom0 "$@"\n' > $DIR/d0; chmod 755 $DIR/d0
systemctl --user start dom0-mux@$LAB; sleep 8; systemctl --user is-active dom0-mux@$LAB
timeout 120 $DIR/d0 'hostname; cat /proc/sys/kernel/random/boot_id; rpm -q qubes-core-dom0 xen-runtime; uname -r; uptime; qvm-ls --raw-data --fields NAME,STATE | tr "\n" " "' < /dev/null
echo "SETUP_RC=$?"
