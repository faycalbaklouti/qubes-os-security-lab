#!/bin/bash
set -euo pipefail

echo "=== LEAD 1 (qubes-core-admin#810) - ARM 3: REVERT TO BASELINE (e4f81ba169bc) ==="
echo "utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "env_note=nested Qubes OS 4.3.2 lab reverted to baseline e4f81ba1, KSM on at L0"

rpm -Uvh --nodeps --force /root/repro/qubes-core-dom0-4.4.1.e4f81ba1-1.fc41.noarch.rpm
rpm -q qubes-core-dom0
sha256sum /usr/lib/python3.13/site-packages/qubes/vm/qubesvm.py /usr/lib/python3.13/site-packages/qubes/qmemman/systemstate.py /usr/lib/python3.13/site-packages/qubes/app.py /usr/lib/python3.13/site-packages/qubes/tests/integ/misc.py
systemctl restart qubes-qmemman qubesd
sleep 3

qvm-prefs work allowed_reboots 0
qvm-start work
DOMID=$(qvm-prefs work xid)
echo "started work domid=$DOMID"
SINCE=$(date -u "+%Y-%m-%d %H:%M:%S")
qvm-run -p -u root work 'setsid -f sh -c "sleep 0.5; reboot" >/dev/null 2>&1 </dev/null' </dev/null || true
for _ in $(seq 1 90); do
  if journalctl -u qubesd --since "$SINCE" --no-pager 2>/dev/null | grep -q "_check_reboot_counter"; then
    sleep 2
    break
  fi
  if xl list "$DOMID" 2>/dev/null | awk 'NR==2 {print $5}' | grep -q 's'; then
    sleep 3
    break
  fi
  sleep 1
done

journalctl -u qubesd --since "$SINCE" --no-pager
xl list
qvm-ls work
echo "xid_after_reboot=$(qvm-prefs work xid)"
set +e
qvm-kill work
echo "QVM_KILL_RC=$?"
set -e

xl destroy "$DOMID" || true
systemctl restart qubesd
sleep 3
xl list
echo "LEAD1_ARM3_DONE"
