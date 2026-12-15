#!/bin/bash
set -u
LOG=/tmp/openbsd-check/dom0-update-full.log
exec > "$LOG" 2>&1

cleanup() {
  echo "=== CLEANUP ==="
  if qvm-check --quiet openbsd-8 2>/dev/null; then
    qvm-shutdown --wait --timeout 120 openbsd-8 2>/dev/null || qvm-kill openbsd-8 2>/dev/null || true
    qvm-remove -f openbsd-8 2>/dev/null || true
  fi
  qvm-ls --raw-list | grep -E 'openbsd-8' || echo "CLEAN_DOM0_QVM_LS"
  echo "DOM0_UPDATE_FULL_FINISHED"
}
trap cleanup EXIT

echo "=== ENV ==="
date -u
hostname
cat /proc/sys/kernel/random/boot_id
uname -r
rpm -q qubes-core-dom0 qubes-core-admin-client xen-hypervisor
sha256sum /tmp/openbsd-check/qubes-template-openbsd-8-8.0.1-1.noarch.rpm /tmp/openbsd-check/RPM-GPG-KEY-qubes-bsd-guests

qvm-template --keyring /tmp/openbsd-check/RPM-GPG-KEY-qubes-bsd-guests install --skip-start --name openbsd-8 /tmp/openbsd-check/qubes-template-openbsd-8-8.0.1-1.noarch.rpm
IRC=$?
echo "install_rc=$IRC"
[ "$IRC" -eq 0 ] || exit 1
qvm-prefs openbsd-8 memory 2048
qvm-prefs openbsd-8 maxmem 2048
qvm-prefs openbsd-8 qrexec_timeout 600
qvm-features openbsd-8 qrexec 1

T0=$(date +%s)
qvm-start openbsd-8
RC=$?
T1=$(date +%s)
echo "start_rc=$RC elapsed=$((T1-T0))s"
[ "$RC" -eq 0 ] || exit 1

echo "=== WAIT FOR UPDATES PROXY AND REORDER_KERNEL ==="
qvm-run -p -u root openbsd-8 '
for i in $(jot 60); do
  . /usr/local/libexec/qubes/qubes-update-env
  [ -n "$QUBES_UPDATES_PROXY" ] && ! pgrep -f reorder_kernel >/dev/null 2>&1 && break
  sleep 5
done
echo "proxy_ready=$QUBES_UPDATES_PROXY reorder_running=$(pgrep -f reorder_kernel >/dev/null 2>&1 && echo yes || echo no)"
echo "syspatch_l_before=$(syspatch -l | wc -l)"
echo "var_syspatch_before=$(ls /var/syspatch | wc -l)"
echo "--- syspatch -c before ---"
syspatch -c
echo "syspatch_c_before_rc=$?"
echo "--- hashes before ---"
sha256 /usr/lib/libz.so.7.2 /usr/X11R6/lib/libXpm.so.10.0 /usr/X11R6/lib/libX11.so.19.0 /usr/X11R6/bin/Xorg /usr/local/libexec/qubes/qubes-img-rgba /usr/local/libexec/qubes/qubes-set-monitor-layout /usr/local/libexec/qubes/qgui-xwin
'
echo "dom0_updates_available_before=$(qvm-features openbsd-8 updates-available 2>&1 || echo UNSET)"
qvm-run -p -u root openbsd-8 '/usr/local/libexec/qubes/upgrades-status-notify started-by-init; echo notify_rc=$?'
echo "dom0_updates_available_after_manual_notify=$(qvm-features openbsd-8 updates-available 2>&1 || echo UNSET)"

echo "=== RUN qubes.InstallUpdatesGUI ==="
T0=$(date +%s)
qvm-run -p -u root openbsd-8 /etc/qubes-rpc/qubes.InstallUpdatesGUI
URC=$?
T1=$(date +%s)
echo "update_rc=$URC elapsed=$((T1-T0))s"

echo "=== AFTER SYSPATCH ==="
qvm-run -p -u root openbsd-8 '
echo "syspatch_l_after=$(syspatch -l | wc -l)"
syspatch -l
. /usr/local/libexec/qubes/qubes-update-env
echo "--- syspatch -c after ---"
syspatch -c
echo "syspatch_c_after_rc=$?"
echo "--- hashes after ---"
sha256 /usr/lib/libz.so.7.2 /usr/X11R6/lib/libXpm.so.10.0 /usr/X11R6/lib/libX11.so.19.0 /usr/X11R6/bin/Xorg /usr/local/libexec/qubes/qubes-img-rgba /usr/local/libexec/qubes/qubes-set-monitor-layout /usr/local/libexec/qubes/qgui-xwin
echo "--- unpack_dname check in patched libc ---"
objdump -d /usr/lib/libc.so.104.0 2>/dev/null | grep -A 80 "<unpack_dname>:" | grep -E "0x402|0x100" || echo "no objdump in guest"
'
echo "dom0_updates_available_after=$(qvm-features openbsd-8 updates-available 2>&1 || echo UNSET)"
echo "DOM0_UPDATE_FULL_OK"
