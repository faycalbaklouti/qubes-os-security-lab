#!/bin/bash
set -euo pipefail

echo "=== LEAD 1 (qubes-core-admin#810) - ARM 1: BASELINE (e4f81ba169bc + libvirt 0020) ==="
echo "utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "hostname=$(hostname)"
echo "env_note=nested Qubes OS 4.3.2 lab upgraded in-place to main e4f81ba1 + libvirt patch 0020, KSM on at L0"
uname -a
xl info | grep -E 'xen_version|total_memory|free_memory|nr_cpus'

echo "=== Install libvirt 10.5.0-3.reboot + qubes-core-dom0 baseline (e4f81ba1) ==="
for vm in work peer disp-test1; do
  if qvm-check --running "$vm" 2>/dev/null; then
    qvm-kill "$vm" || true
  fi
  if xl list "$vm" >/dev/null 2>&1; then
    xl destroy "$vm" || true
  fi
done
sleep 2

rpm -Uvh --force \
  /root/repro/libvirt-libs-10.5.0-3.reboot.fc41.x86_64.rpm \
  /root/repro/libvirt-client-10.5.0-3.reboot.fc41.x86_64.rpm \
  /root/repro/libvirt-daemon-common-10.5.0-3.reboot.fc41.x86_64.rpm \
  /root/repro/libvirt-daemon-10.5.0-3.reboot.fc41.x86_64.rpm \
  /root/repro/libvirt-daemon-driver-interface-10.5.0-3.reboot.fc41.x86_64.rpm \
  /root/repro/libvirt-daemon-driver-libxl-10.5.0-3.reboot.fc41.x86_64.rpm \
  /root/repro/libvirt-daemon-driver-nodedev-10.5.0-3.reboot.fc41.x86_64.rpm \
  /root/repro/libvirt-daemon-lock-10.5.0-3.reboot.fc41.x86_64.rpm \
  /root/repro/libvirt-daemon-plugin-lockd-10.5.0-3.reboot.fc41.x86_64.rpm \
  /root/repro/libvirt-daemon-proxy-10.5.0-3.reboot.fc41.x86_64.rpm \
  /root/repro/libvirt-daemon-xen-10.5.0-3.reboot.fc41.x86_64.rpm \
  /root/repro/python3-libvirt-10.5.0-3.reboot.fc41.x86_64.rpm
rpm -Uvh --nodeps --force /root/repro/qubes-core-dom0-4.4.1.e4f81ba1-1.fc41.noarch.rpm

rpm -q qubes-core-dom0 libvirt-daemon-driver-libxl libvirt-libs python3-libvirt
sha256sum /usr/lib/python3.13/site-packages/qubes/vm/qubesvm.py /usr/lib/python3.13/site-packages/qubes/qmemman/systemstate.py /usr/lib/python3.13/site-packages/qubes/app.py /usr/lib/python3.13/site-packages/qubes/tests/integ/misc.py
python3 -c 'import libvirt; print("VIR_DOMAIN_EVENT_STOPPED_REBOOT =", libvirt.VIR_DOMAIN_EVENT_STOPPED_REBOOT)'
grep -n on_reboot /usr/share/qubes/templates/libvirt/xen.xml
sed -i 's/^log-level = .*/log-level = 10/' /etc/qubes/qmemman.conf
grep '^log-level' /etc/qubes/qmemman.conf

echo "=== Restart libvirt, qmemman, and qubesd ==="
for svc in virtxend libvirtd qubes-qmemman qubesd; do
  if systemctl list-unit-files "${svc}.service" >/dev/null 2>&1 && systemctl is-enabled "${svc}.service" >/dev/null 2>&1 || systemctl is-active "${svc}.service" >/dev/null 2>&1; then
    systemctl restart "${svc}.service"
  fi
done
sleep 3
systemctl is-active qubesd qubes-qmemman
qvm-ls work

echo "=== [1a] Unit tests on dom0 against installed baseline e4f81ba1 ==="
set +e
PYTHONPATH=/root/repro python3 -m unittest -v test_lead1_admin_reboot
echo "UNIT_BASELINE_RC=$?"
set -e

echo "=== [1b] Default AppVM (allowed_reboots=0) guest-requested reboot ==="
qvm-prefs work allowed_reboots 0
echo "allowed_reboots=$(qvm-prefs work allowed_reboots)"
qvm-start work
DOMID=$(qvm-prefs work xid)
echo "started work domid=$DOMID"

echo "--- Direct qmemman save_mem test on baseline (int vs str bug) ---"
python3 - "$DOMID" << 'PY'
import sys, qubes.qmemman.client
c = qubes.qmemman.client.QMemmanClient()
try:
    res = c.save_mem(int(sys.argv[1]))
    print("BASELINE_QMEMMAN_SAVE_MEM =", res)
finally:
    c.close()
PY
journalctl -u qubes-qmemman -n 10 --no-pager

wait_for_reboot_crash() {
  local since="$1"
  local domid="$2"
  for _ in $(seq 1 90); do
    if journalctl -u qubesd --since "$since" --no-pager 2>/dev/null | grep -q "_check_reboot_counter"; then
      sleep 2
      return 0
    fi
    if xl list "$domid" 2>/dev/null | awk 'NR==2 {print $5}' | grep -q 's'; then
      sleep 3
      return 0
    fi
    sleep 1
  done
}

SINCE=$(date -u "+%Y-%m-%d %H:%M:%S")
qvm-run -p -u root work 'setsid -f sh -c "sleep 0.5; reboot" >/dev/null 2>&1 </dev/null' </dev/null || true
wait_for_reboot_crash "$SINCE" "$DOMID"

echo "--- qubesd journal after guest reboot (allowed_reboots=0) ---"
journalctl -u qubesd --since "$SINCE" --no-pager
echo "--- xl list after guest reboot ---"
xl list
echo "--- qvm-ls work ---"
qvm-ls work
echo "--- qvm-prefs xid (stale cached domid check) ---"
qvm-prefs work xid
echo "--- qvm-kill work (expected to fail) ---"
set +e
qvm-kill work
echo "QVM_KILL_RC=$?"
echo "--- qvm-start work (expected to fail while preserved domain exists) ---"
qvm-start work
echo "QVM_START_RC=$?"
set -e

echo "--- Recover via xl destroy + qubesd restart ---"
xl destroy "$DOMID" || true
systemctl restart qubesd
sleep 3
xl list
qvm-ls work

echo "=== [1c] Opted-in AppVM (allowed_reboots=1) guest-requested reboot ==="
qvm-prefs work allowed_reboots 1
qvm-start work
DOMID2=$(qvm-prefs work xid)
echo "started work (allowed_reboots=1) domid=$DOMID2"
SINCE2=$(date -u "+%Y-%m-%d %H:%M:%S")
qvm-run -p -u root work 'setsid -f sh -c "sleep 0.5; reboot" >/dev/null 2>&1 </dev/null' </dev/null || true
wait_for_reboot_crash "$SINCE2" "$DOMID2"
journalctl -u qubesd --since "$SINCE2" --no-pager
xl list
qvm-ls work
xl destroy "$DOMID2" || true
systemctl restart qubesd
sleep 3
qvm-prefs work allowed_reboots 0

echo "=== [1d] Disposable VM (auto_cleanup=True) guest-requested reboot ==="
if qvm-check disp-test1 2>/dev/null; then qvm-remove -f disp-test1 || true; fi
qvm-create --class DispVM --template default-dvm --label red --property auto_cleanup=True disp-test1
qvm-prefs disp-test1 netvm ""
qvm-prefs disp-test1 guivm ""
qvm-prefs disp-test1 audiovm ""
qvm-prefs disp-test1 memory 600
qvm-prefs disp-test1 maxmem 800
qvm-prefs disp-test1 vcpus 2
qvm-prefs disp-test1 qrexec_timeout 360
qvm-start disp-test1
DDOMID=$(qvm-prefs disp-test1 xid)
echo "started disposable disp-test1 domid=$DDOMID"
SINCE3=$(date -u "+%Y-%m-%d %H:%M:%S")
qvm-run -p -u root disp-test1 'setsid -f sh -c "sleep 0.5; reboot" >/dev/null 2>&1 </dev/null' </dev/null || true
wait_for_reboot_crash "$SINCE3" "$DDOMID"
journalctl -u qubesd --since "$SINCE3" --no-pager
echo "--- xl list after dispvm reboot ---"
xl list
echo "--- qvm-ls disp-test1 (still present, not auto-cleaned) ---"
qvm-ls disp-test1 || true
xl destroy "$DDOMID" || true
systemctl restart qubesd
sleep 3
qvm-remove -f disp-test1 || true
echo "LEAD1_ARM1_DONE"
