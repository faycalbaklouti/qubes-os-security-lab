#!/bin/bash
# same-class collision: two AppVMs whose disp-mgmt names truncate to the same 31 chars
D=/root/e2e/T6-live
A=e2e-t6l-workstation18-dvm
B=e2e-t6l-workstation18-dvm2
qvm-create --class AppVM --template e2e-t6l-workstation18 --label red $B
qvm-prefs $B management_dispvm e2e-t6l-mgmt-dvm; qvm-prefs $B netvm ""
qvm-start --skip-if-running $A; qvm-start --skip-if-running $B
for i in 1 2 3; do
  echo "=== appvm-pair-$i $(date -u +%FT%TZ) ==="
  for v in $A $B; do qvm-run -q -u root $v 'rm -f /root/t6l-marker'; : > /var/log/qubes/mgmt-$v.log; done
  ( while sleep 0.5; do qvm-ls --raw-data --fields NAME,STATE 2>/dev/null | grep '^disp-mgmt-e2e' | sed "s/^/[$(date -u +%T.%N | cut -c1-12)] /"; done ) > $D/pair-$i.disp-watch.txt 2>&1 &
  W=$!
  echo "\$ qubesctl --skip-dom0 --targets=$A,$B --show-output state.sls e2e-t6l.marker"
  timeout 900 qubesctl --skip-dom0 --targets=$A,$B --show-output state.sls e2e-t6l.marker 2>&1 | grep -v -E "DeprecationWarning|codecs.open|resource_tracker|warnings.warn"
  echo "qubesctl rc=${PIPESTATUS[0]}"
  kill $W
  echo "--- disp-mgmt states seen:"; awk '{print $2}' $D/pair-$i.disp-watch.txt | sort | uniq -c
  for v in $A $B; do echo "--- marker in $v:"; qvm-run -p -u root $v 'cat /root/t6l-marker 2>&1'; done
  for v in $A $B; do echo "--- mgmt-$v.log (filtered):"; grep -v -E "DeprecationWarning|codecs.open|resource_tracker|warnings.warn|output: *-+$|output: *$" /var/log/qubes/mgmt-$v.log | cut -c1-240 | tail -25; done
  echo "--- leftover disp-mgmt:"; qvm-ls --raw-data --fields NAME,STATE | grep '^disp-mgmt-' || echo none
  echo "--- policy file:"; cat /run/qubes/policy.d/30-qubesctl-salt.policy 2>&1
done
