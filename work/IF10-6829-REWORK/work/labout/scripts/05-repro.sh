#!/bin/bash
# IF10-6829-REWORK, qubes-issues#6829: change the netvm of a running HVM that only uses its emulated network card,
# then change it while the HVM is halted. Each capture starts after the step above it has finished.
TAG=${1:?tag}
. /root/completion-20261212/IF10-6829-REWORK/scripts/common.sh
L=$D/logs/repro-$TAG; rm -rf $L; mkdir -p $L
exec > >(tee -a $L/dom0.log) 2>&1
header repro-$TAG
QUBES=$HVM; load_ips $HVM
qvm-shutdown --wait --timeout 120 $HVM 2>/dev/null
qvm-prefs $HVM netvm $A
qvm-start --skip-if-running $A $B
start_hvm $HVM
netstate $HVM
capture 1-netvm-fwa 20 $A $B
step qvm-prefs $HVM netvm $B
netstate $HVM
capture 2-after-netvm-fwb 20 $A $B
step qvm-prefs $HVM netvm "''"
netstate $HVM
capture 3-after-netvm-none 20 $A $B
echo "  $(ts) guest: last results of its traffic loop, its addresses and routes"
qvm-run -p -u root $HVM 'tail -4 /root/traffic.log; ip -br addr; ip route' 2>&1 | sed 's/^/    guest: /'
echo "#### $(ts) netvm change while the HVM is halted"
qvm-shutdown --wait --timeout 120 $HVM && echo "  $(ts) $HVM halted"
step qvm-prefs $HVM netvm $B
start_hvm $HVM
netstate $HVM
capture 4-restarted-on-fwb 20 $A $B
qvm-shutdown --wait --timeout 120 $HVM
qvm-prefs $HVM netvm $A
echo "== repro-$TAG end $(date -u +%FT%TZ)"
