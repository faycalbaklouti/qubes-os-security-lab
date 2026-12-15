#!/bin/bash
# EXP-U27-ver: private nested lab lab-u27v on e2e1 for the S3 arms (aws3 and aws4 were overloaded); 4 vCPUs, 12 GiB per this host's rules
set -u
LAB=lab-u27v; DIR=/srv/e2e/$LAB; VM=$DIR/vm; W=/srv/e2e/runs/EXP-U27-ver
exec >> $W/logs/boot-lab.log 2>&1
echo "== $(date -u +%FT%TZ) L0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) KSM run=$(cat /sys/kernel/mm/ksm/run) (nested lab, KSM on at L0) load $(cut -d' ' -f1-3 /proc/loadavg)"
if [ -e $VM/$LAB.qcow2 ]; then echo "overlay exists already"; else mkdir -p $VM; qemu-img create -q -f qcow2 -b /srv/e2e/base/base-20261212.qcow2 -F qcow2 $VM/$LAB.qcow2 && echo "overlay created"; fi
ls -la /srv/e2e/base/base-20261212.qcow2
LAB_SMP=4 LAB_MEM=12288 BOOT_TIMEOUT=1500 /srv/e2e/scripts/boot-lab.sh $LAB
echo "BOOT_RC=$? $(date -u +%FT%TZ)"
D=$VM/mux; mkdir -p -m 700 $D
cp -p /srv/e2e/lab2/vm/mux/id_ed25519 /srv/e2e/lab2/vm/mux/id_ed25519.pub /srv/e2e/lab2/vm/mux/known_hosts $D/
sed "s#/srv/e2e/lab2/#/srv/e2e/$LAB/#g; s#proxy.sh lab2#proxy.sh $LAB#; s#ServerAliveCountMax 10#ServerAliveCountMax 60#" /srv/e2e/lab2/vm/mux/ssh_config > $D/ssh_config; chmod 600 $D/ssh_config
grep -c "lab-u27v" $D/ssh_config
PUBKEY=$(cat $D/id_ed25519.pub)
python3 /srv/e2e/scripts/dom0-exec.py $VM/hvc1.sock "mkdir -p -m 700 /root/.ssh && grep -qF '$PUBKEY' /root/.ssh/authorized_keys 2>/dev/null || echo '$PUBKEY' >> /root/.ssh/authorized_keys; chmod 600 /root/.ssh/authorized_keys; systemctl start sshd; systemctl is-active sshd" 90
printf '#!/bin/bash\nexec ssh -F /srv/e2e/lab-u27v/vm/mux/ssh_config dom0 "$@"\n' > $DIR/d0; chmod 755 $DIR/d0
systemctl --user start dom0-mux@$LAB; sleep 8; systemctl --user is-active dom0-mux@$LAB
timeout 120 $DIR/d0 'hostname; cat /proc/sys/kernel/random/boot_id; rpm -q qubes-core-dom0; uptime' < /dev/null
echo "SETUP_RC=$?"
