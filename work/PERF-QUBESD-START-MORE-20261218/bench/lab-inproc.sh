#!/bin/bash
# In-process A/B in the R4.4 lab dom0 (as root, read-only for qubesd): copies of qubes.xml with 16, 116 and 316 qubes
# (trim-store.py), one counting run per arm and size, then 50 rounds in which every arm runs once in a fresh process
# (bm_start.py: import of qubesd plus an offline load, code of the arm on PYTHONPATH), the order rotated each round.
# The installed package and the running qubesd are not touched.
# usage: systemd-run --unit pqm-inproc bash /root/pqm/lab-inproc.sh <runs> <arm>...   (trees in /root/pqm/trees/<arm>)
set -u
D=/root/pqm
RUNS=$1
shift
ARMS=("$@")
N=${#ARMS[@]}
O=$D/results/inproc
mkdir -p "$O"
exec > "$O/bm-ab.log" 2>&1
echo "== bm-ab2 start $(date -u +%FT%TZ) host lab-r44 boot_id $(cat /proc/sys/kernel/random/boot_id) ksm_run $(cat /sys/kernel/mm/ksm/run) $(rpm -q qubes-core-dom0 python3 xen | tr '\n' ' ')"
echo "cpu: $(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2) nproc $(nproc); load $(cat /proc/loadavg)"
echo "running domains: $(xl list | tail -n +2 | awk '{print $1}' | tr '\n' ' ')"
for arm in "${ARMS[@]}"; do echo "$arm tree $(cat $D/trees/$arm/TREE)"; done
cp /var/lib/qubes/qubes.xml "$O/qubes-316.xml"
for n in 16 116 316; do python3 "$D/trim-store.py" "$O/qubes-316.xml" $n "$O/store-$n.xml"; done
for n in 16 116 316; do for arm in "${ARMS[@]}"; do echo "count $arm $n $(PYTHONPATH=$D/trees/$arm python3 $D/bm_start.py --store $O/store-$n.xml --count)"; done; done
for n in 16 116 316; do
    for r in $(seq 1 "$RUNS"); do
        for k in $(seq 0 $((N - 1))); do
            arm=${ARMS[$(( (k + r) % N ))]}
            echo "run $arm $n $r $(cut -d' ' -f1 /proc/loadavg) $(PYTHONPATH=$D/trees/$arm python3 $D/bm_start.py --store $O/store-$n.xml)"
        done
    done
    echo "size $n done $(date -u +%FT%TZ) load $(cat /proc/loadavg)"
done
echo "== bm-ab2 end $(date -u +%FT%TZ)"
touch "$O/done"
