#!/bin/bash
set -euo pipefail

cleanup_t44() {
  local rc=$?
  set +e
  if [ -f /var/tmp/t44/t44_dom0_qdb_tests.py ]; then
    python3 /var/tmp/t44/t44_dom0_qdb_tests.py stop_qdb t44-qdb-vm >/dev/null 2>&1
  fi
  if qvm-check t44-qdb-vm >/dev/null 2>&1; then
    qvm-shutdown --wait --timeout 30 --force t44-qdb-vm >/dev/null 2>&1 || qvm-kill t44-qdb-vm >/dev/null 2>&1
    qvm-remove -f t44-qdb-vm >/dev/null 2>&1
  fi
  pkill -9 -f "qubesdb-daemon.*[[:space:]]t44-qdb-vm$" >/dev/null 2>&1
  rm -f /var/log/qubes/qubesdb.t44-qdb-vm.log /var/run/qubes/qubesdb.t44-qdb-vm.pid /var/run/qubes/qubesdb.t44-qdb-vm.sock 2>/dev/null
  rm -rf /var/tmp/t44 2>/dev/null
  exit "$rc"
}
trap cleanup_t44 EXIT

echo "=== Trace 44: Live Qubes OS 4.3.2 dom0 official qubes-db-4.3.4-1.fc41 (R4.3 current-testing) #11322 verification + Dec-08 rebased v4.3.4 s6 & Pass-2 pre/post Xen vchan tests ==="
echo "Date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
cat /etc/qubes-release
uname -r
xl info | grep xen_version
rpm -q xen-hypervisor kernel qubes-core-dom0 qubes-db qubes-db-dom0 qubes-db-libs python3-qubesdb qubes-gui-daemon qubes-gui-dom0

# Record exact stock pre-test /usr state (leaving /usr 100% untouched throughout)
rpm -V qubes-db qubes-db-dom0 qubes-db-libs python3-qubesdb qubes-gui-daemon qubes-gui-dom0 && echo "PRE_TEST_RPM_VERIFY (qubes-db, qubes-db-dom0, qubes-db-libs, python3-qubesdb, qubes-gui-daemon, qubes-gui-dom0): CLEAN (0 modified files)"
USR_STAT_BEFORE=$(stat -c "%n|%F|size=%s|mode=%a|uid=%u|gid=%g|mtime=%Y" /usr/bin/qubesdb-daemon /usr/sbin/qubesdb-daemon /usr/lib64/libqubesdb.so /usr/bin/qubes-guid)
echo "Pre-test /usr stat snapshot:"
echo "$USR_STAT_BEFORE"
echo "readlink /usr/sbin/qubesdb-daemon => $(readlink /usr/sbin/qubesdb-daemon)"
echo "Stock RPM DB digest check for qubes-db & qubes-db-libs:"
rpm -q --dump qubes-db | grep -E "^/usr/(s?bin)/qubesdb-daemon "
rpm -q --dump qubes-db-libs | grep -E "^/usr/lib64/libqubesdb.so "
sha256sum /usr/sbin/qubesdb-daemon /usr/bin/qubesdb-daemon /usr/lib64/libqubesdb.so /usr/bin/qubesdb-cmd

echo ""
echo "=== [0. Fetch official signed qubes-db 4.3.4-1.fc41 RPMs from Qubes R4.3 current-testing via sys-net HTTPS + rpm -K PGP verification] ==="
mkdir -p /var/tmp/t44/rpms /var/tmp/t44/v434
REPO_URL="https://yum.qubes-os.org/r4.3/current-testing/dom0/fc41/rpm"
for pkg in \
  qubes-db-4.3.4-1.fc41.x86_64.rpm \
  qubes-db-dom0-4.3.4-1.fc41.x86_64.rpm \
  qubes-db-libs-4.3.4-1.fc41.x86_64.rpm \
  python3-qubesdb-4.3.4-1.fc41.x86_64.rpm
do
  qvm-run --pass-io sys-net "curl -4 -fsSL '$REPO_URL/$pkg'" > "/var/tmp/t44/rpms/$pkg"
done
sha256sum /var/tmp/t44/rpms/*.rpm
rpm -K -v /var/tmp/t44/rpms/*.rpm

for rpmf in /var/tmp/t44/rpms/*.rpm; do
  (cd /var/tmp/t44/v434 && rpm2cpio "$rpmf" | cpio -idm --quiet)
done
echo "--- Extracted official 4.3.4-1.fc41 vs rebuilt 4.3.4+s6+pass2 SHA-256 manifest ---"
sha256sum \
  /usr/bin/qubesdb-daemon \
  /usr/lib64/libqubesdb.so \
  /var/tmp/t44/v434/usr/bin/qubesdb-daemon \
  /var/tmp/t44/v434/usr/lib64/libqubesdb.so \
  /var/tmp/t44/v434/usr/bin/qubesdb-cmd \
  /var/tmp/t44/v434/usr/lib64/python3.13/site-packages/qubesdb.cpython-313-x86_64-linux-gnu.so \
  /var/tmp/t44/patched/usr/sbin/qubesdb-daemon \
  /var/tmp/t44/patched/usr/lib64/libqubesdb.so \
  /var/tmp/t44/patched/usr/bin/qubesdb-cmd \
  /var/tmp/t44/patched/usr/lib64/python3.13/site-packages/qubesdb.cpython-313-x86_64-linux-gnu.so \
  /var/tmp/t44/t44_argv_spy.so \
  /var/tmp/t44/t44_s6_wire_probe \
  /var/tmp/t44/t44_guest_qdb_vchan.py \
  /var/tmp/t44/t44_dom0_qdb_tests.py

echo ""
echo "=== [1. Create isolated throwaway offline red AppVM t44-qdb-vm (fedora-44-xfce, netvm='', label=red)] ==="
if qvm-check t44-qdb-vm >/dev/null 2>&1; then
  qvm-kill t44-qdb-vm >/dev/null 2>&1 || true
  qvm-remove -f t44-qdb-vm
fi
qvm-create --class AppVM --template fedora-44-xfce --label red --property netvm="" t44-qdb-vm
qvm-prefs t44-qdb-vm memory 400
qvm-prefs t44-qdb-vm maxmem 1200
qvm-start t44-qdb-vm
DOMID=$(qvm-prefs t44-qdb-vm xid)
INIT_QDB_PID=$(cat /var/run/qubes/qubesdb.t44-qdb-vm.pid)
echo "t44-qdb-vm running: domid=$DOMID label=$(qvm-prefs t44-qdb-vm label) netvm=$(qvm-prefs t44-qdb-vm netvm)"
echo "qubesd-launched initial daemon: pid=$INIT_QDB_PID exe=$(readlink "/proc/$INIT_QDB_PID/exe") sha256=$(sha256sum "/proc/$INIT_QDB_PID/exe" | awk '{print $1}')"

qvm-run --pass-io -u root --no-gui t44-qdb-vm \
  "cat > /tmp/t44_guest_qdb_vchan.py && chmod 0755 /tmp/t44_guest_qdb_vchan.py && sha256sum /tmp/t44_guest_qdb_vchan.py && rpm -q qubes-db qubes-db-libs qubes-db-vm && systemctl stop qubes-db.service" \
  < /var/tmp/t44/t44_guest_qdb_vchan.py

echo ""
echo "=== [2. PART 1 (#11322 over live Xen vchan): Stock 4.3.3-1.fc41 vs Official Signed 4.3.4-1.fc41 (Upstream PR #86) vs 4.3.4+s6+pass2] ==="
echo "--- [2A. Stock 4.3.3-1.fc41 daemon (/usr/bin/qubesdb-daemon, fb0b4327...) + stock 4.3.3 client] ---"
python3 /var/tmp/t44/t44_dom0_qdb_tests.py run_11322 \
  t44-qdb-vm "$DOMID" \
  /usr/bin/qubesdb-daemon - \
  /usr/bin/qubesdb-write - \
  "stock-4.3.3" "11322-stock-v433"

echo ""
echo "--- [2B-1. Official Qubes-signed 4.3.4-1.fc41 daemon + 4.3.4-1.fc41 client (upstream PR #86)] ---"
python3 /var/tmp/t44/t44_dom0_qdb_tests.py run_11322 \
  t44-qdb-vm "$DOMID" \
  /var/tmp/t44/v434/usr/bin/qubesdb-daemon /var/tmp/t44/v434/usr/lib64 \
  /var/tmp/t44/v434/usr/bin/qubesdb-write /var/tmp/t44/v434/usr/lib64 \
  "official-4.3.4" "11322-official-v434"

echo ""
echo "--- [2B-2. Official Qubes-signed 4.3.4-1.fc41 daemon scrubbing unzeroed 4.3.3 client header] ---"
python3 /var/tmp/t44/t44_dom0_qdb_tests.py run_11322 \
  t44-qdb-vm "$DOMID" \
  /var/tmp/t44/v434/usr/bin/qubesdb-daemon /var/tmp/t44/v434/usr/lib64 \
  /usr/bin/qubesdb-write - \
  "v434-scrubs-v433" "11322-v434-daemon-scrub"

echo ""
echo "--- [2C. Rebuilt 4.3.4+s6+pass2 daemon + 4.3.4+s6+pass2 client] ---"
python3 /var/tmp/t44/t44_dom0_qdb_tests.py run_11322 \
  t44-qdb-vm "$DOMID" \
  /var/tmp/t44/patched/usr/sbin/qubesdb-daemon /var/tmp/t44/patched/usr/lib64 \
  /var/tmp/t44/patched/usr/bin/qubesdb-write /var/tmp/t44/patched/usr/lib64 \
  "patched-4.3.4" "11322-patched-v434-s6-pass2"

echo ""
echo "=== [3. PART 2A (Pass-2 Q1 CMD_RM empty path, Q2 RESP_OK carrying data, & WATCH/UNWATCH carrying data): Official 4.3.4-1.fc41 PRE-FIX vs 4.3.4+s6+pass2 POST-FIX] ==="
echo "--- [3A. PRE-FIX: Official signed qubes-db-4.3.4-1.fc41 over live Xen vchan & dom0 socket] ---"
python3 /var/tmp/t44/t44_dom0_qdb_tests.py run_pass2 \
  t44-qdb-vm "$DOMID" \
  /var/tmp/t44/v434/usr/bin/qubesdb-daemon /var/tmp/t44/v434/usr/lib64 \
  "pass2-pre-official-v434"

echo ""
echo "--- [3B. POST-FIX: Rebuilt qubes-db-4.3.4 + s6 + pass2 (6160aa3c...) over live Xen vchan & dom0 socket] ---"
python3 /var/tmp/t44/t44_dom0_qdb_tests.py run_pass2 \
  t44-qdb-vm "$DOMID" \
  /var/tmp/t44/patched/usr/sbin/qubesdb-daemon /var/tmp/t44/patched/usr/lib64 \
  "pass2-post-v434-s6-pass2"

echo ""
echo "=== [4. PART 2B (s6 fixes: qubesdb-cmd -r -e argv mutation, python3-qubesdb stale ENOENT -> EINVAL, & libqubesdb.so wire EPROTO): Official 4.3.4-1.fc41 PRE-FIX vs 4.3.4+s6+pass2 POST-FIX] ==="
echo "--- [4A. PRE-FIX: Official signed 4.3.4-1.fc41 client/lib/python] ---"
python3 /var/tmp/t44/t44_dom0_qdb_tests.py run_s6 \
  t44-qdb-vm \
  /var/tmp/t44/v434/usr/bin \
  /var/tmp/t44/v434/usr/lib64 \
  /var/tmp/t44/v434/usr/lib64/python3.13/site-packages \
  /var/tmp/t44/t44_argv_spy.so \
  /var/tmp/t44/t44_s6_wire_probe \
  "s6-pre-official-v434"

echo ""
echo "--- [4B. POST-FIX: Rebuilt 4.3.4 + s6 + pass2 client/lib/python] ---"
python3 /var/tmp/t44/t44_dom0_qdb_tests.py run_s6 \
  t44-qdb-vm \
  /var/tmp/t44/patched/usr/bin \
  /var/tmp/t44/patched/usr/lib64 \
  /var/tmp/t44/patched/usr/lib64/python3.13/site-packages \
  /var/tmp/t44/t44_argv_spy.so \
  /var/tmp/t44/t44_s6_wire_probe \
  "s6-post-v434-s6-pass2"

echo ""
echo "=== [5. Live dom0 <-> t44-qdb-vm bidirectional QubesDB sync self-test under 4.3.4+s6+pass2 & full cleanup] ==="
python3 /var/tmp/t44/t44_dom0_qdb_tests.py start_qdb \
  t44-qdb-vm "$DOMID" \
  /var/tmp/t44/patched/usr/sbin/qubesdb-daemon /var/tmp/t44/patched/usr/lib64 \
  "sync-selftest-v434-s6-pass2"
qvm-run --pass-io -u root --no-gui t44-qdb-vm "systemctl start qubes-db.service && systemctl is-active qubes-db.service" </dev/null
sleep 1
LD_LIBRARY_PATH=/var/tmp/t44/patched/usr/lib64 /var/tmp/t44/patched/usr/bin/qubesdb-write -d t44-qdb-vm /live-v434/dom0-to-vm synced-dom0-to-vm-ok
VM_READ_VAL=$(qvm-run --pass-io -u root --no-gui t44-qdb-vm "qubesdb-read /live-v434/dom0-to-vm" </dev/null)
echo "dom0 -> t44-qdb-vm replicated read: $VM_READ_VAL"
qvm-run --pass-io -u root --no-gui t44-qdb-vm "qubesdb-write /live-v434/vm-to-dom0 synced-vm-to-dom0-ok" </dev/null
DOM0_READ_VAL=$(LD_LIBRARY_PATH=/var/tmp/t44/patched/usr/lib64 /var/tmp/t44/patched/usr/bin/qubesdb-read -d t44-qdb-vm /live-v434/vm-to-dom0)
echo "t44-qdb-vm -> dom0 replicated read: $DOM0_READ_VAL"
LD_LIBRARY_PATH=/var/tmp/t44/patched/usr/lib64 /var/tmp/t44/patched/usr/bin/qubesdb-rm -d t44-qdb-vm /live-v434/
[ "$VM_READ_VAL" = "synced-dom0-to-vm-ok" ] && [ "$DOM0_READ_VAL" = "synced-vm-to-dom0-ok" ] && echo "BIDIRECTIONAL_SYNC_SELFTEST: OK"

if qvm-shutdown --wait --timeout 30 --force t44-qdb-vm; then
  echo "T44_VM_SHUTDOWN: CLEAN (qvm-shutdown --wait --timeout 30 --force)"
else
  qvm-kill t44-qdb-vm
  echo "T44_VM_SHUTDOWN: FORCED_KILL (qvm-kill after qvm-shutdown timeout)"
fi
python3 /var/tmp/t44/t44_dom0_qdb_tests.py stop_qdb t44-qdb-vm
qvm-remove -f t44-qdb-vm
! qvm-check t44-qdb-vm >/dev/null 2>&1 && echo "T44_VM_REMOVED: OK"
rm -f /var/log/qubes/qubesdb.t44-qdb-vm.log /var/run/qubes/qubesdb.t44-qdb-vm.pid /var/run/qubes/qubesdb.t44-qdb-vm.sock
rm -rf /var/tmp/t44
[ ! -e /var/tmp/t44 ] && echo "VAR_TMP_T44_REMOVED: OK"

rpm -V qubes-db qubes-db-dom0 qubes-db-libs python3-qubesdb qubes-gui-daemon qubes-gui-dom0 && echo "POST_TEST_RPM_VERIFY (qubes-db, qubes-db-dom0, qubes-db-libs, python3-qubesdb, qubes-gui-daemon, qubes-gui-dom0): CLEAN (0 modified files)"
USR_STAT_AFTER=$(stat -c "%n|%F|size=%s|mode=%a|uid=%u|gid=%g|mtime=%Y" /usr/bin/qubesdb-daemon /usr/sbin/qubesdb-daemon /usr/lib64/libqubesdb.so /usr/bin/qubes-guid)
[ "$USR_STAT_BEFORE" = "$USR_STAT_AFTER" ] && [ "$(readlink /usr/sbin/qubesdb-daemon)" = "../bin/qubesdb-daemon" ] && echo "DOM0_USR_100PCT_STOCK_AND_UNTOUCHED_VERIFIED: IDENTICAL"
echo "TRACE_44_COMPLETE"
