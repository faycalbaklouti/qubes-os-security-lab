#!/bin/bash
set -euo pipefail

echo "=== LEAD 1 (qubes-core-admin#810) - ARM 3: REVERT TO BASELINE (e4f81ba169bc) ==="
echo "utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "env_note=nested Qubes OS 4.3.2 lab (qubes-udrver on aws4) reverted to baseline e4f81ba1, KSM on at L0"

rpm -Uvh --nodeps --force /root/udrver/qubes-core-dom0-4.4.1.e4f81ba1-1.fc41.noarch.rpm
rpm -q qubes-core-dom0
sha256sum /usr/lib/python3.13/site-packages/qubes/vm/qubesvm.py /usr/lib/python3.13/site-packages/qubes/qmemman/systemstate.py /usr/lib/python3.13/site-packages/qubes/app.py /usr/lib/python3.13/site-packages/qubes/tests/integ/misc.py
systemctl restart qubes-qmemman qubesd
sleep 3

qvm-prefs e2e-udrver-v1 allowed_reboots 0
qvm-start e2e-udrver-v1
DOMID=$(qvm-prefs e2e-udrver-v1 xid)
echo "started e2e-udrver-v1 domid=$DOMID"
SINCE=$(date -u "+%Y-%m-%d %H:%M:%S")
qvm-run -p -u root e2e-udrver-v1 'setsid -f sh -c "sleep 0.5; reboot" >/dev/null 2>&1 </dev/null' </dev/null || true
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
qvm-ls e2e-udrver-v1
echo "xid_after_reboot=$(qvm-prefs e2e-udrver-v1 xid)"
set +e
qvm-kill e2e-udrver-v1
echo "QVM_KILL_RC=$?"
set -e

xl destroy "$DOMID" || true
systemctl restart qubesd
sleep 3
xl list
echo "LEAD1_ARM3_DONE"
