set -u
W=/srv/qubes-lab/runs/ADV20-REMOTEVM
mkdir -p $W/logs $W/scripts
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)" >> $W/logs/host.log
cat /proc/loadavg; free -g | sed -n 2p
for LAB in adv20a adv20b; do
  DIR=/srv/e2e/$LAB; VM=$DIR/vm
  if [ -e $DIR ]; then echo "EXISTS $DIR (not touching)"; ls -la $VM | head; continue; fi
  mkdir -p $VM
  qemu-img create -q -f qcow2 -b /srv/e2e/base/base-20261212.qcow2 -F qcow2 $VM/$LAB.qcow2
  echo "created $VM/$LAB.qcow2"
done
cat > $W/scripts/boot-both.sh <<'EOS'
#!/bin/bash
W=/srv/qubes-lab/runs/ADV20-REMOTEVM
( LAB_SMP=6 LAB_MEM=14336 /srv/e2e/scripts/boot-lab.sh adv20a > $W/logs/boot-adv20a.log 2>&1; echo "BOOT_EXIT adv20a $?" >> $W/logs/boot-adv20a.log ) &
sleep 20
( LAB_SMP=4 LAB_MEM=10240 /srv/e2e/scripts/boot-lab.sh adv20b > $W/logs/boot-adv20b.log 2>&1; echo "BOOT_EXIT adv20b $?" >> $W/logs/boot-adv20b.log ) &
wait
EOS
chmod +x $W/scripts/boot-both.sh
setsid nohup $W/scripts/boot-both.sh > $W/logs/boot-both.out 2>&1 < /dev/null &
sleep 3
pgrep -af 'qemu-system.*adv20' | cut -c1-120
echo STARTED
