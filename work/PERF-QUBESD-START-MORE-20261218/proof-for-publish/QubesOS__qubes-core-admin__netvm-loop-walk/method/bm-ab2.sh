#!/bin/bash
# Bare-metal A/B of a qubesd-like start (dom0 as root, read-only for the host): copies of qubes.xml with N qubes behind
# one firewall qube (synth-store2.py), one counting run per arm and size, then RUNS rounds in which every arm runs
# once in a fresh process (bm_start.py: import of qubesd plus an offline load), the order rotated each round.
# Nothing on the system changes: no package swap, no qubesd restart, no qube created.
# usage: systemd-run --unit pqm-bm bash bm-ab2.sh <dir> <runs> <arm>...   (code of each arm in <dir>/trees/<arm>/qubes)
set -u
D=$1; RUNS=$2; shift 2
ARMS=("$@"); N=${#ARMS[@]}
SIZES=${SIZES:-16 116 316}
O=$D/results; mkdir -p "$O"
exec > "$O/bm-ab.log" 2>&1
echo "== bm-ab2 start $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) ksm_run $(cat /sys/kernel/mm/ksm/run) $(rpm -q qubes-core-dom0 python3 xen | tr '\n' ' ')"
echo "cpu: $(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2) nproc $(nproc); load $(cat /proc/loadavg)"
echo "running domains: $(xl list | tail -n +2 | awk '{print $1}' | tr '\n' ' ')"
echo "SWAP.log tail at start: $(tail -1 /root/e2e/SWAP.log)"
for arm in "${ARMS[@]}"; do echo "$arm tree $(cat $D/trees/$arm/TREE) app.py $(sha256sum $D/trees/$arm/qubes/app.py | cut -c1-16)"; done
for n in $SIZES; do [ -f $D/store-$n.xml ] || python3 $D/synth-store2.py /var/lib/qubes/qubes.xml default-dvm $n $D/store-$n.xml; echo "store-$n.xml $(sha256sum $D/store-$n.xml | cut -c1-16)"; done
for n in $SIZES; do for arm in "${ARMS[@]}"; do echo "count $arm $n $(PYTHONPATH=$D/trees/$arm python3 $D/bm_start.py --store $D/store-$n.xml --count)"; done; done
for n in $SIZES; do
  for r in $(seq 1 $RUNS); do
    for k in $(seq 0 $((N-1))); do
      arm=${ARMS[$(( (k + r) % N ))]}
      echo "run $arm $n $r $(cut -d' ' -f1 /proc/loadavg) $(PYTHONPATH=$D/trees/$arm python3 $D/bm_start.py --store $D/store-$n.xml)"
    done
  done
  echo "size $n done $(date -u +%FT%TZ) load $(cat /proc/loadavg)"
done
echo "SWAP.log tail at end: $(tail -1 /root/e2e/SWAP.log)"
echo "running domains: $(xl list | tail -n +2 | awk '{print $1}' | tr '\n' ' ')"
echo "== bm-ab2 end $(date -u +%FT%TZ)"
touch $O/done
