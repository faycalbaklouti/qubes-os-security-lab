#!/bin/bash
set -u
LOG=/tmp/openbsd-check/dom0-update.log
exec > "$LOG" 2>&1

cleanup() {
  echo "=== CLEANUP ==="
  if qvm-check --quiet openbsd-8 2>/dev/null; then
    qvm-shutdown --wait --timeout 120 openbsd-8 2>/dev/null || qvm-kill openbsd-8 2>/dev/null || true
    qvm-remove -f openbsd-8 2>/dev/null || true
  fi
  qvm-ls --raw-list | grep -E 'openbsd-8' || echo "CLEAN_DOM0_QVM_LS"
  echo "DOM0_UPDATE_FINISHED"
}
trap cleanup EXIT

echo "=== ENV ==="
date -u
hostname
cat /proc/sys/kernel/random/boot_id
uname -r
rpm -q qubes-core-dom0 qubes-core-admin-client xen-hypervisor
xl info | grep -E 'xen_version|total_memory|free_memory|nr_cpus'
sha256sum /tmp/openbsd-check/qubes-template-openbsd-8-8.0.1-1.noarch.rpm /tmp/openbsd-check/RPM-GPG-KEY-qubes-bsd-guests

echo "=== INSTALL LOCAL RPM WITH --keyring --skip-start ==="
qvm-template --keyring /tmp/openbsd-check/RPM-GPG-KEY-qubes-bsd-guests install --skip-start --name openbsd-8 /tmp/openbsd-check/qubes-template-openbsd-8-8.0.1-1.noarch.rpm
IRC=$?
echo "install_rc=$IRC"
[ "$IRC" -eq 0 ] || exit 1
qvm-prefs openbsd-8 memory 2048
qvm-prefs openbsd-8 maxmem 2048
qvm-prefs openbsd-8 qrexec_timeout 600
qvm-features openbsd-8 qrexec 1

echo "=== START TEMPLATE ==="
T0=$(date +%s)
qvm-start openbsd-8
RC=$?
T1=$(date +%s)
echo "start_rc=$RC elapsed=$((T1-T0))s"
[ "$RC" -eq 0 ] || exit 1

echo "=== BEFORE SYSPATCH ==="
qvm-run -p -u root openbsd-8 '
echo "syspatch_l_count=$(syspatch -l | wc -l)"
echo "var_syspatch_count=$(ls /var/syspatch | wc -l)"
. /usr/local/libexec/qubes/qubes-update-env
echo "proxy=$QUBES_UPDATES_PROXY"
echo "--- syspatch -c ---"
syspatch -c
echo "syspatch_c_rc=$?"
echo "--- hashes before ---"
sha256 /usr/lib/libc.so.104.0 /usr/lib/libz.so.7.2 /usr/X11R6/lib/libXpm.so.10.0 /usr/X11R6/lib/libX11.so.19.0 /usr/X11R6/bin/Xorg /usr/local/libexec/qubes/qubes-img-rgba /usr/local/libexec/qubes/qubes-set-monitor-layout /usr/local/libexec/qubes/qgui-xwin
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
echo "syspatch_l_count=$(syspatch -l | wc -l)"
. /usr/local/libexec/qubes/qubes-update-env
echo "--- syspatch -c after ---"
syspatch -c
echo "syspatch_c_after_rc=$?"
echo "--- hashes after ---"
sha256 /usr/lib/libc.so.104.0 /usr/lib/libz.so.7.2 /usr/X11R6/lib/libXpm.so.10.0 /usr/X11R6/lib/libX11.so.19.0 /usr/X11R6/bin/Xorg /usr/local/libexec/qubes/qubes-img-rgba /usr/local/libexec/qubes/qubes-set-monitor-layout /usr/local/libexec/qubes/qgui-xwin
'
echo "dom0_updates_available_after=$(qvm-features openbsd-8 updates-available 2>&1 || echo UNSET)"
echo "DOM0_UPDATE_OK"
