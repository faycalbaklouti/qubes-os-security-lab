#!/bin/bash
set -euo pipefail

echo "=== LEAD 1 (qubes-core-admin#810) - ARM 2: PATCHED (e4f81ba1.fix) ==="
echo "utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "env_note=nested Qubes OS 4.3.2 lab upgraded in-place to main e4f81ba1 + fix, KSM on at L0"

rpm -Uvh --nodeps --force /root/repro/qubes-core-dom0-4.4.1.e4f81ba1.fix-1.fc41.noarch.rpm
rpm -q qubes-core-dom0 libvirt-daemon-driver-libxl python3-libvirt
sha256sum /usr/lib/python3.13/site-packages/qubes/vm/qubesvm.py /usr/lib/python3.13/site-packages/qubes/qmemman/systemstate.py /usr/lib/python3.13/site-packages/qubes/app.py /usr/lib/python3.13/site-packages/qubes/tests/integ/misc.py
systemctl restart qubes-qmemman qubesd
sleep 3
systemctl is-active qubesd qubes-qmemman

echo "=== [2a] Unit tests on dom0 against patched e4f81ba1.fix ==="
set +e
PYTHONPATH=/root/repro python3 -m unittest -v test_lead1_admin_reboot
echo "UNIT_PATCHED_RC=$?"
set -e

echo "=== [2b] Default AppVM (allowed_reboots=0) guest-requested reboot ==="
qvm-prefs work allowed_reboots 0
qvm-start work
DOMID=$(qvm-prefs work xid)
echo "started work domid=$DOMID"
SINCE=$(date -u "+%Y-%m-%d %H:%M:%S")
qvm-run -p -u root work 'setsid -f sh -c "sleep 0.5; reboot" >/dev/null 2>&1 </dev/null' </dev/null || true
for i in $(seq 1 120); do
  if ! xl list work >/dev/null 2>&1 && [ "$(qvm-ls --raw-data -O STATE work)" = "Halted" ]; then
    break
  fi
  sleep 1
done
journalctl -u qubesd --since "$SINCE" --no-pager
xl list
qvm-ls work
echo "xid_after_reboot=$(qvm-prefs work xid)"

echo "=== [2c] Opted-in AppVM (allowed_reboots=1): reboot #1 restarts, reboot #2 halts ==="
qvm-prefs work allowed_reboots 1
qvm-start work
DOMID1=$(qvm-prefs work xid)
STIME1=$(qvm-prefs work start_time)
echo "before reboot #1: domid=$DOMID1 start_time=$STIME1 counter=$(qvm-prefs work allowed_reboots_counter)"
SINCE2=$(date -u "+%Y-%m-%d %H:%M:%S")
qvm-run -p -u root work 'setsid -f sh -c "sleep 0.5; reboot" >/dev/null 2>&1 </dev/null' </dev/null || true

RESTARTED=NO
for i in $(seq 1 360); do
  CUR_XID=$(qvm-prefs work xid 2>/dev/null || echo -1)
  CUR_STATE=$(qvm-ls --raw-data -O STATE work 2>/dev/null || echo Unknown)
  if [ "$CUR_STATE" = "Running" ] && [ "$CUR_XID" != "-1" ] && [ "$CUR_XID" != "$DOMID1" ]; then
    RESTARTED=YES
    break
  fi
  sleep 1
done
echo "after reboot #1: restarted=$RESTARTED new_xid=$(qvm-prefs work xid) new_start_time=$(qvm-prefs work start_time) counter=$(qvm-prefs work allowed_reboots_counter)"
qvm-run --pass-io work 'echo REBOOT1_ALIVE_OK'
echo "--- qubesd + qmemman logs for reboot #1 ---"
journalctl -u qubesd --since "$SINCE2" --no-pager | tail -n 40
journalctl -u qubes-qmemman --since "$SINCE2" --no-pager | grep -E 'save_mem|holds|claim_mem|releasing reserved|skipping domain|TypeError|Traceback' | tail -n 20 || true

echo "--- Reboot #2 (exceeds allowed_reboots=1, must halt cleanly and destroy domain) ---"
SINCE3=$(date -u "+%Y-%m-%d %H:%M:%S")
qvm-run -p -u root work 'setsid -f sh -c "sleep 0.5; reboot" >/dev/null 2>&1 </dev/null' </dev/null || true
for i in $(seq 1 120); do
  if ! xl list work >/dev/null 2>&1 && [ "$(qvm-ls --raw-data -O STATE work)" = "Halted" ]; then
    break
  fi
  sleep 1
done
journalctl -u qubesd --since "$SINCE3" --no-pager | tail -n 30
xl list
qvm-ls work
echo "after reboot #2: xid=$(qvm-prefs work xid) counter=$(qvm-prefs work allowed_reboots_counter)"
qvm-prefs work allowed_reboots 0

echo "=== [2d] Disposable VM (auto_cleanup=True) guest-requested reboot ==="
if qvm-check disp-test2 2>/dev/null; then qvm-remove -f disp-test2 || true; fi
qvm-create --class DispVM --template default-dvm --label red --property auto_cleanup=True disp-test2
qvm-prefs disp-test2 netvm ""
qvm-prefs disp-test2 guivm ""
qvm-prefs disp-test2 audiovm ""
qvm-prefs disp-test2 memory 600
qvm-prefs disp-test2 maxmem 800
qvm-prefs disp-test2 vcpus 2
qvm-prefs disp-test2 qrexec_timeout 360
qvm-start disp-test2
qvm-run -p -u root disp-test2 'setsid -f sh -c "sleep 0.5; reboot" >/dev/null 2>&1 </dev/null' </dev/null || true
for i in $(seq 1 120); do
  if ! qvm-check disp-test2 2>/dev/null; then
    break
  fi
  sleep 1
done
echo "disp2 exists after reboot: $(qvm-check disp-test2 2>/dev/null && echo YES || echo NO)"
xl list

echo "=== [2e] Live qmemman save_mem + 16s expiration (release_unclaimed_mem %s fix) ==="
qvm-start work
DOMID_QM=$(qvm-prefs work xid)
SINCE_QM=$(date -u "+%Y-%m-%d %H:%M:%S")
python3 - "$DOMID_QM" << 'PY'
import sys, qubes.qmemman.client
c = qubes.qmemman.client.QMemmanClient()
try:
    res = c.save_mem(int(sys.argv[1]))
    print("PATCHED_QMEMMAN_SAVE_MEM =", res)
finally:
    c.close()
PY
qvm-kill work
sleep 17
qvm-start work
journalctl -u qubes-qmemman --since "$SINCE_QM" --no-pager | grep -E 'save_mem|holds|skipping domain|releasing reserved|TypeError|Traceback' | tail -n 25 || true

echo "=== [2f] MUST-KEEP-WORKING REGRESSION CHECKS ==="
echo "--- 1. qvm-shutdown --wait ---"
qvm-shutdown --wait work
echo "after qvm-shutdown: state=$(qvm-ls --raw-data -O STATE work) xid=$(qvm-prefs work xid)"
echo "--- 2. start after stop + guest poweroff ---"
qvm-start work
qvm-run -p -u root work 'setsid -f sh -c "sleep 0.5; poweroff" >/dev/null 2>&1 </dev/null' </dev/null || true
for i in $(seq 1 120); do
  if ! xl list work >/dev/null 2>&1 && [ "$(qvm-ls --raw-data -O STATE work)" = "Halted" ]; then
    break
  fi
  sleep 1
done
echo "after guest poweroff: state=$(qvm-ls --raw-data -O STATE work) xid=$(qvm-prefs work xid)"
echo "--- 3. start + qvm-kill ---"
qvm-start work
qvm-kill work
sleep 3
echo "after qvm-kill: state=$(qvm-ls --raw-data -O STATE work) xid=$(qvm-prefs work xid)"
echo "--- 4. Disposable auto_cleanup after normal poweroff ---"
qvm-create --class DispVM --template default-dvm --label red --property auto_cleanup=True disp-test3
qvm-prefs disp-test3 netvm ""
qvm-prefs disp-test3 guivm ""
qvm-prefs disp-test3 audiovm ""
qvm-prefs disp-test3 memory 600
qvm-prefs disp-test3 maxmem 800
qvm-prefs disp-test3 vcpus 2
qvm-prefs disp-test3 qrexec_timeout 360
qvm-start disp-test3
qvm-run -p -u root disp-test3 'setsid -f sh -c "sleep 0.5; poweroff" >/dev/null 2>&1 </dev/null' </dev/null || true
for i in $(seq 1 120); do
  if ! qvm-check disp-test3 2>/dev/null; then
    break
  fi
  sleep 1
done
echo "disp3 exists after poweroff: $(qvm-check disp-test3 2>/dev/null && echo YES || echo NO)"
echo "--- 5. Upstream qmemman unit suite on patched dom0 ---"
set +e
python3 -m unittest qubes.tests.qmemman
echo "QMEMMAN_UNIT_RC=$?"
set -e
xl list
echo "LEAD1_ARM2_DONE"
