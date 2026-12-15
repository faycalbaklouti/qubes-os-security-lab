#!/bin/bash
# EXP-U7 finding-01: does one qube's request delay an unrelated qube's qrexec calls? (dom0, perf3bm)
# Usage: f1_cross.sh <attacker-qube> <victim-qube> <N> <tag>
A="$1"; V="$2"; N="$3"; TAG="$4"
L=/root/e2e/EXP-U7
F="$L/victim-$N-$TAG.txt"
echo "== host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) date $(date -u +%FT%TZ)"
rpm -q qubes-core-dom0
echo "== victim $V times 'qrexec-client-vm dom0 qubes.GetRandomizedTime' 5x per second; attacker $A sends $N new entries"
qvm-run -p --no-gui -u user "$V" 'bash /home/user/f1_victim.sh 150' </dev/null > "$F" 2>&1 &
VP=$!
sleep 5
echo "== $(date -u +%T) attacker starts"
qvm-run -p --no-gui -u user "$A" "python3 /home/user/f1_vm_flood.py $N $TAG" </dev/null 2>&1
echo "== $(date -u +%T) attacker done"
sleep 4
kill $VP 2>/dev/null; wait $VP 2>/dev/null
qvm-run --no-gui -u user "$V" 'pkill -f f1_victim.sh' </dev/null >/dev/null 2>&1
echo "== victim calls: $(wc -l < "$F") samples; median $(sed 's/.*call_ms=\([0-9]*\).*/\1/' "$F" | sort -n | awk '{a[NR]=$1} END{print a[int((NR+1)/2)]}') ms; slowest:"
sort -t= -k2 -n "$F" | tail -3
echo "== supported-rpc.* on $A now: $(qvm-features "$A" </dev/null | grep -c '^supported-rpc\.'); qubes.xml bytes $(stat -c %s /var/lib/qubes/qubes.xml)"
