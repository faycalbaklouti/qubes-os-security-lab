#!/bin/bash
set -u
OUT=/root/completion-20261212/EXP-U29/live
LOG=$OUT/clean-t6-t5a-t8.log
exec > >(tee $LOG) 2>&1
ts() { date -u +%FT%T.%3NZ; }
echo "=== clean live suite start $(ts) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) virtxend=$(pgrep -x virtxend) ==="

FEID=$(xl domid e2e-u29-app); NETID=$(xl domid e2e-u29-net)
echo "current FEID=$FEID NETID=$NETID"
xl network-list e2e-u29-app
virsh -c xen:/// domiflist e2e-u29-app | sed '/^$/d'

echo "--- [B] Clean t6-fe-flap-devd on fresh unpoisoned vif ---"
timeout 120 qvm-run -q -u root --pass-io e2e-u29-net "pgrep -a xl; journalctl -b --no-pager | grep -c 'vif-route-qubes'" </dev/null
timeout 120 qvm-run -q -u root --pass-io e2e-u29-app 'D=/local/domain/$(xenstore-read domid)/device/vif/0; for i in $(seq 1 60); do for s in 5 6 1 3 4; do xenstore-write $D/state $s; done; done; echo final_fe_state=$(xenstore-read $D/state)' </dev/null
sleep 3
timeout 120 qvm-run -q -u root --pass-io e2e-u29-net "pgrep -a xl; journalctl -b --no-pager | grep -c 'vif-route-qubes'; echo be_state=\$(xenstore-read /local/domain/$NETID/backend/vif/$FEID/0/state)" </dev/null
qvm-prefs e2e-u29-app netvm ''; echo "detach after clean flap rc=$?"
xl network-list e2e-u29-app
virsh -c xen:/// domiflist e2e-u29-app | sed '/^$/d'
qvm-prefs e2e-u29-app netvm e2e-u29-net; echo "reattach after clean flap rc=$?"
xl network-list e2e-u29-app

echo "--- [C] Clean t5a-stall-only (NO t5c type corruption) ---"
timeout 120 qvm-run -q -u root --pass-io e2e-u29-net "export B=/local/domain/$NETID/backend/vif/$FEID/0; nohup sh -c 'for i in \$(seq 1 300); do xenstore-write \$B/state 4 2>/dev/null; sleep 0.1; done' >/dev/null 2>&1 & echo stalling \$B" </dev/null
s=$(date +%s.%N); qvm-prefs e2e-u29-app netvm '' 2>&1; rc=$?; e=$(date +%s.%N)
echo "stall-only detach rc=$rc elapsed=$(echo "$e - $s" | bc)s"
echo "# xl network-list after stall-only detach:"; xl network-list e2e-u29-app
echo "# virsh domiflist after stall-only detach:"; virsh -c xen:/// domiflist e2e-u29-app | sed '/^$/d'
echo "# xenstore FE/libxl/BE:"; xenstore-ls /local/domain/$FEID/device/vif 2>&1; xenstore-ls /libxl/$FEID/device/vif 2>&1; xenstore-ls /local/domain/$NETID/backend/vif 2>&1
sleep 32
echo "# retry qvm-prefs netvm '' after staller stopped:"; qvm-prefs e2e-u29-app netvm '' 2>&1; echo "retry rc=$?"
echo "# retry qvm-prefs netvm sys-firewall:"; qvm-prefs e2e-u29-app netvm sys-firewall 2>&1; echo "retry2 rc=$?"

echo "--- [D] Restart e2e-u29-app fresh and run t8-shutdown-under-stall ---"
timeout 120 qvm-shutdown --wait --force e2e-u29-app; echo "shutdown wedged rc=$?"
qvm-prefs e2e-u29-app netvm e2e-u29-net; echo "reset netvm rc=$?"
timeout 240 qvm-start e2e-u29-app; echo "start2 rc=$?"
FEID=$(xl domid e2e-u29-app)
echo "FEID2=$FEID NETID=$NETID"
timeout 120 qvm-run -q -u root --pass-io e2e-u29-net "export B=/local/domain/$NETID/backend/vif/$FEID/0; nohup sh -c 'for i in \$(seq 1 500); do xenstore-write \$B/state 4 2>/dev/null; sleep 0.1; done' >/dev/null 2>&1 & echo stalling \$B" </dev/null
s=$(date +%s.%N); timeout 240 qvm-shutdown --wait --timeout 120 e2e-u29-app 2>&1; rc=$?; e=$(date +%s.%N)
echo "t8 shutdown under stall rc=$rc elapsed=$(echo "$e - $s" | bc)s"
echo "# leftovers for old FEID2=$FEID:"
xenstore-ls -f /libxl/$FEID 2>&1 | head -5
xenstore-ls -f /local/domain/$NETID/backend/vif/$FEID 2>&1 | head -5
xl list | grep -E "Name|e2e-u29"
echo "virtxend pid after all: $(pgrep -x virtxend)"
echo "=== clean live suite end $(ts) ==="
