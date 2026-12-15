set -u
W=/srv/qubes-lab/runs/ADV20-REMOTEVM
for L in adv20a adv20b; do echo "== $L"; tail -n 4 $W/logs/boot-$L.log 2>&1; done
cat /proc/loadavg
pgrep -af 'qemu-system.*adv20' | cut -c1-90
