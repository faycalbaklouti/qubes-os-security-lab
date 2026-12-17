#!/bin/bash
# IF10-6829-REWORK must-keep-working list, part 2: default_netvm changes while several qubes run on the default netvm,
# first without and then with an HVM on it that uses its emulated network card; then setting the netvm that HVM uses
TAG=${1:?tag}
. /root/completion-20261212/IF10-6829-REWORK/scripts/common.sh
L=$D/logs/default-$TAG; rm -rf $L; mkdir -p $L
exec > >(tee -a $L/dom0.log) 2>&1
header default-$TAG
ORIG=$(qubes-prefs default_netvm)
QUBES="$APVH $BPV $ZPVH $HVMPV $HVM"; load_ips $QUBES
qvm-shutdown --wait --timeout 120 $QUBES 2>/dev/null
for q in $QUBES; do qvm-prefs --default $q netvm; done
echo "lab only: $A is not used here, stopped to save CPU in the nested lab"
qvm-shutdown --wait --timeout 120 $A 2>/dev/null
qvm-start --skip-if-running $B
curls() { local q; for q in $APVH $BPV $ZPVH $HVMPV; do echo -n "${q#$P-}=$(curl_code $q) "; done; }
echo "#### part 1: change default_netvm while PVH, PV and PV-driver HVM qubes run on it (emulated-card HVM halted)"
for q in $APVH $BPV $ZPVH $HVMPV; do start_retry $q && traffic $q; done
sleep 5
netstate $QUBES
capture p1-1-before 15 $ORIG $B
step qubes-prefs default_netvm $B; sleep 5
netstate $QUBES
capture p1-2-after-change 15 $ORIG $B
echo "    curl http://<public-ip>/: $(curls)"
step qubes-prefs default_netvm $ORIG; sleep 5
netstate $QUBES
capture p1-3-after-change-back 15 $ORIG $B
echo "    curl http://<public-ip>/: $(curls)"
echo "#### part 2: the same change while an HVM that uses its emulated network card also runs on the default netvm"
echo "lab only: $HVMPV stopped before part 2 to save CPU and memory in the nested lab"
qvm-shutdown --wait --timeout 120 $HVMPV
QUBES="$APVH $BPV $ZPVH $HVM"
start_hvm $HVM
netstate $QUBES
capture p2-1-before 20 $ORIG $B
step qubes-prefs default_netvm $B
echo "    default_netvm is now $(qubes-prefs default_netvm)"
netstate $QUBES
capture p2-2-after-attempt 20 $ORIG $B
echo "    curl http://<public-ip>/: $(curls)"
echo "#### part 3: set the netvm the emulated-card HVM already uses, then reset it to the default"
step qvm-prefs $HVM netvm "$(qubes-prefs default_netvm)"
step qvm-prefs --default $HVM netvm
netstate $HVM
echo "#### cleanup"
qvm-shutdown --wait --timeout 120 $QUBES
[ "$(qubes-prefs default_netvm)" = "$ORIG" ] || qubes-prefs default_netvm "$ORIG"
echo "  $(ts) test qubes halted, default_netvm=$(qubes-prefs default_netvm)"
echo "== default-$TAG end $(date -u +%FT%TZ)"
