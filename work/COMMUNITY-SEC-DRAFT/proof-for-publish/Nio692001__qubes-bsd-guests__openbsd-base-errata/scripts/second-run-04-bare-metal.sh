#!/bin/bash
set -u
LOG=/tmp/openbsd-check/bm-ver.log
exec > "$LOG" 2>&1

cleanup() {
  echo "=== CLEANUP ==="
  rm -f /etc/qubes/policy.d/29-openbsd-8.policy
  for q in openbsd-8-obsd-net openbsd-8-obsd2 openbsd-8-obsd openbsd-8-lin openbsd-8-net openbsd-8; do
    if qvm-check --quiet "$q" 2>/dev/null; then
      qvm-prefs "$q" netvm '' 2>/dev/null || true
      qvm-shutdown --wait --timeout 60 "$q" 2>/dev/null || qvm-kill "$q" 2>/dev/null || true
      qvm-remove -f "$q" 2>/dev/null || true
    fi
  done
  qvm-ls --raw-list | grep -E 'openbsd-8' || echo "CLEAN_QVM_LS"
  ls -la /etc/qubes/repo-templates /etc/qubes/repo-templates/keys
  echo "BM_VER_FINISHED"
}
trap cleanup EXIT

echo "=== ENV ==="
date -u
hostname
cat /proc/sys/kernel/random/boot_id
uname -r
rpm -q qubes-core-dom0 qubes-core-admin-client xen-hypervisor
xl info | grep -E 'xen_version|total_memory|free_memory|nr_cpus'
echo "ksm_run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo none)"
echo "check_updates_vm=$(qubes-prefs check_updates_vm)"
echo "default_qrexec_timeout=$(qubes-prefs default_qrexec_timeout)"
sha256sum /tmp/openbsd-check/qubes-template-openbsd-8-8.0.1-1.noarch.rpm /tmp/openbsd-check/RPM-GPG-KEY-qubes-bsd-guests
rpm -qa gpg-pubkey | sort > /tmp/openbsd-check/gpg-before.txt

echo "=== TEST 1: LOCAL RPM INSTALL WITH STOCK TIMEOUT (60s) ON BARE METAL ==="
T0=$(date +%s)
qvm-template install --keyring /tmp/openbsd-check/RPM-GPG-KEY-qubes-bsd-guests /tmp/openbsd-check/qubes-template-openbsd-8-8.0.1-1.noarch.rpm
IRC=$?
T1=$(date +%s)
echo "install_rc=$IRC elapsed=$((T1-T0))s"
rpm -q qubes-template-openbsd-8 2>&1 || true
rpm -qa gpg-pubkey | sort > /tmp/openbsd-check/gpg-after.txt
diff -u /tmp/openbsd-check/gpg-before.txt /tmp/openbsd-check/gpg-after.txt && echo "GPG_RPMDB_UNCHANGED"
echo "--- features right after install ---"
qvm-features openbsd-8
journalctl -u qubesd --since "@$T0" --no-pager | grep -E 'openbsd-8' | tail -20 || true

qvm-prefs openbsd-8 memory 2048
qvm-prefs openbsd-8 qrexec_timeout 240
if ! qvm-features openbsd-8 qrexec >/dev/null 2>&1; then
  echo "QREXEC_DROPPED_ON_BARE_METAL_60S"
  qvm-start openbsd-8
  timeout 20 qvm-run -p -u root openbsd-8 uname -a 2>&1; echo "qvm_run_without_qrexec_rc=$?"
  qvm-shutdown --wait --timeout 120 openbsd-8 || qvm-kill openbsd-8
  qvm-features openbsd-8 qrexec 1
else
  echo "QREXEC_KEPT_ON_BARE_METAL_60S"
fi

echo "=== TEST 2: TEMPLATE BOOT ==="
T0=$(date +%s)
qvm-start openbsd-8
T1=$(date +%s)
echo "template_boot_elapsed=$((T1-T0))s"
qvm-run -p -u root openbsd-8 '
echo "uname: $(uname -a)"
echo "syspatch_l_count: $(syspatch -l | wc -l)"
echo "var_syspatch_count: $(ls /var/syspatch 2>/dev/null | wc -l)"
sha256 /usr/lib/libc.so.104.0 /usr/lib/libz.so.7.2 /usr/X11R6/lib/libXpm.so.10.0 /usr/X11R6/bin/Xorg /usr/local/libexec/qubes/qubes-img-rgba /usr/local/libexec/qubes/qubes-set-monitor-layout
ls -la /bsd.xen* /usr/local/libexec/qubes/qrexec-fork-server
echo "myname: $(cat /etc/myname)"
echo "qubes_late_log:"
cat /var/log/qubes/qubes-late.log 2>&1 || true
echo "update_check_proc:"
pgrep -lf qubes-update-check-loop 2>&1; echo "rc=$?"
echo "xnb_net_proc:"
pgrep -lf qubes-xnb-net 2>&1; echo "rc=$?"
echo "readvertise_log:"
cat /var/log/qubes/qubes-readvertise.log 2>&1 || true
echo "openinvm_exists:"
ls -la /etc/qubes-rpc/qubes.OpenInVM /etc/qubes-rpc/qubes.OpenURL 2>&1 || true
'
echo "--- dom0 features after first complete template boot ---"
qvm-features openbsd-8
echo "--- dom0 qubesdb qubes-update-check ---"
qubesdb-read -d openbsd-8 /qubes-service/qubes-update-check 2>&1; echo "rc=$?"
echo "--- GetImageRGBA live check ---"
python3 - << 'PY' | qvm-run -p openbsd-8 '/etc/qubes-rpc/qubes.GetImageRGBA' | head -c 64 | xxd
import zlib, struct
def chunk(t, d):
    return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
ihdr = struct.pack(">IIBBBBB", 2, 2, 8, 2, 0, 0, 0)
raw = b"\x00" + b"\xff\x00\x00\x00\xff\x00" + b"\x00" + b"\x00\x00\xff\xff\xff\xff"
png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b"")
import sys
sys.stdout.buffer.write(b"-\n" + png)
PY
echo ""
qvm-shutdown --wait --timeout 120 openbsd-8
# The script went on with tests of other findings, which are not part of this report.
