#!/bin/bash
exec 2>&1
echo "=== EXP-U51 10-volume-revert $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"

set -u
Q=e2e-exp-u51-rev
qvm-create -t fedora-44-xfce -l red $Q
qvm-prefs $Q netvm ''; qvm-prefs $Q maxmem 0; qvm-prefs $Q memory 800
echo "### page step 1: qvm-volume info (default)"; qvm-volume info $Q:private
echo "### page step 2: qvm-volume config revisions_to_keep 2"; qvm-volume config $Q:private revisions_to_keep 2; qvm-volume info $Q:private | grep -E "revisions_to_keep|List of"
for n in 1 2 3; do
  qvm-start $Q && qvm-run -p -u root $Q "echo generation-$n > /rw/marker; sync; cat /rw/marker"
  qvm-shutdown --wait $Q
  echo "--- after shutdown $n"; qvm-volume info $Q:private | sed -n '/List of/,$p'
done
echo "### lvs revisions"; lvs --noheadings -o lv_name qubes_dom0 | grep "vm-$Q-private"
REVS=$(qvm-volume info $Q:private | sed -n '/List of/,$p' | tail -n +2 | awk '{print $1}')
echo "revisions: $REVS"
OLDEST=$(echo "$REVS" | head -1); NEWEST=$(echo "$REVS" | tail -1)
echo "### revert while running (page says: with the VM stopped)"; qvm-start $Q; qvm-volume revert $Q:private $OLDEST; echo "rc=$?"; qvm-shutdown --wait $Q
echo "### after the running-revert attempt + shutdown"; qvm-volume info $Q:private | sed -n '/List of/,$p'
REVS=$(qvm-volume info $Q:private | sed -n '/List of/,$p' | tail -n +2 | awk '{print $1}'); OLDEST=$(echo "$REVS" | head -1)
echo "### page step 3: revert to oldest $OLDEST (VM stopped)"; qvm-volume revert $Q:private $OLDEST; echo "rc=$?"
qvm-volume info $Q:private | sed -n '/List of/,$p'
qvm-start $Q && qvm-run -p -u root $Q "echo restored-content:; cat /rw/marker"
echo "### what the qube itself can do: shut down repeatedly to push revisions out"
for n in 4 5 6; do qvm-run -p -u root $Q "echo attacker-$n > /rw/marker; sync"; qvm-run -u root $Q "poweroff" ; for i in $(seq 1 60); do qvm-check --running $Q >/dev/null 2>&1 || break; sleep 2; done; echo "--- after in-qube poweroff $n (state: $(qvm-ls --raw-data -O state $Q))"; qvm-volume info $Q:private | sed -n '/List of/,$p'; qvm-start $Q; done
qvm-run -p -u root $Q "cat /rw/marker"; qvm-shutdown --wait $Q
echo "### can the qube see its revisions? (block devices inside)"; qvm-start $Q; qvm-run -p -u root $Q "lsblk -o NAME,SIZE,RO,TYPE"; qvm-shutdown --wait $Q
echo "### default revisions_to_keep of pools and of a new volume"; qvm-pool info vm-pool | grep -E "revisions|driver"; qvm-volume info work:private | grep -E "revisions_to_keep"

