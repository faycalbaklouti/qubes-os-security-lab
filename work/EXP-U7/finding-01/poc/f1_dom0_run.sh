#!/bin/bash
# EXP-U7 finding-01 live run (dom0 side, perf3bm). Bounded: N entries on our own throwaway qube.
# Usage: f1_dom0_run.sh <qube> <N>
set -u
Q="$1"; N="$2"
L=/root/e2e/EXP-U7
echo "== host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) date $(date -u +%FT%TZ)"
rpm -q qubes-core-dom0 qubes-db-dom0 qubes-core-qrexec-dom0
echo "== qube: $(qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE,STATE "$Q")"
echo "== policy rule that lets every qube call it:"
grep -n 'qubes.FeaturesRequest' /etc/qubes/policy.d/90-default.policy
echo "== before: qubes.xml bytes $(stat -c %s /var/lib/qubes/qubes.xml), features on $Q: $(qvm-features "$Q" | wc -l), supported-rpc.*: $(qvm-features "$Q" | grep -c '^supported-rpc\.')"
# latency probe of an unrelated qubesd call while the request is handled
( for i in $(seq 1 400); do s=$(date +%s.%N); qubesd-query -e dom0 admin.vm.List dom0 >/dev/null 2>&1; e=$(date +%s.%N); echo "$s $(echo "$e - $s" | bc)"; sleep 0.1; done ) > "$L/probe-$N.txt" &
PROBE=$!
sleep 1
echo "== in the qube (user 'user', no root): python3 f1_vm_flood.py $N"
qvm-run -p --no-gui -u user "$Q" "python3 /home/user/f1_vm_flood.py $N" 2>&1
sleep 1
kill $PROBE 2>/dev/null; wait $PROBE 2>/dev/null
echo "== unrelated qubesd call (admin.vm.List dom0) latency during the run: max $(sort -k2 -g "$L/probe-$N.txt" | tail -1 | cut -d' ' -f2)s, median $(sort -k2 -g "$L/probe-$N.txt" | awk '{a[NR]=$2} END{print a[int((NR+1)/2)]}')s, samples $(wc -l < "$L/probe-$N.txt")"
echo "== after: qubes.xml bytes $(stat -c %s /var/lib/qubes/qubes.xml), features on $Q: $(qvm-features "$Q" | wc -l), supported-rpc.*: $(qvm-features "$Q" | grep -c '^supported-rpc\.')"
qvm-features "$Q" | grep '^supported-rpc\.u7' | head -3
