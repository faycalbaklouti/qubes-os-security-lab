#!/bin/bash
# End-to-end run for QubesOS/qubes-core-admin-addon-whonix#32 on a Qubes OS 4.3.2 dom0.
# Lane RESUBMIT-V3-core-admin-addon-whonix. Throwaway qubes are named r32-*.
# Stock RPM: 4.3.7-1.fc41 (shipped). PR RPM: 4.3.7 code plus the PR #32 patch
# (main needs qubes-core-dom0 >= 4.4.1, which Qubes OS 4.3.2 doesn't have).
set -u
D=/var/tmp/r32
LANE=RESUBMIT-V3-core-admin-addon-whonix
STOCK=$D/qubes-core-admin-addon-whonix-4.3.7-1.fc41.noarch.rpm
PR=$D/qubes-core-admin-addon-whonix-4.3.7-1.pr32.fc41.noarch.rpm
PYF=/usr/lib/python3.13/site-packages/qubeswhonix/__init__.py
BOOT=$(cat /proc/sys/kernel/random/boot_id)
exec 9>/root/e2e/LOCK
flock -w 600 9 || { echo "LOCK busy"; exit 3; }
exec >>"$D/run.log" 2>&1

ts() { date -u +%FT%TZ; }
swaplog() { echo "$(ts) $LANE: $* (boot_id $BOOT)" >>/root/e2e/SWAP.log; }
run() { echo "\$ $*"; "$@"; echo "[rc=$?]"; }
feat() { echo "$1: anon-timezone=[$(qvm-features "$1" anon-timezone 2>/dev/null)] whonix-ws=[$(qvm-features "$1" whonix-ws 2>/dev/null)] kicksecure=[$(qvm-features "$1" kicksecure 2>/dev/null)]"; }
waitqubesd() { for _ in $(seq 1 60); do qvm-ls >/dev/null 2>&1 && return 0; sleep 1; done; echo "qubesd not answering"; }
restart_qubesd() { run systemctl restart qubesd; waitqubesd; }
install_rpm() {
    run rpm -Uvh --oldpackage --force "$1"
    rpm -q qubes-core-admin-addon-whonix
    sha256sum "$PYF"
    swaplog "installed $(basename "$1")"
}
qdb() {
    echo "[$1:user]\$ qubesdb-read /qubes-timezone; echo qdb-rc=\$?; date"
    timeout 300 qvm-run -p -u user "$1" 'qubesdb-read /qubes-timezone; echo qdb-rc=$?; date'
    echo "[rc=$?]"
    timeout 180 qvm-shutdown --wait "$1" >/dev/null 2>&1
}
fresh_install_path() {
    # What qvm-template install does after unpacking: run qubes.PostInstall in
    # the template; Whonix's post-install hook calls qvm-features-request whonix-ws=1.
    run qvm-features --unset "$1" whonix-ws
    run qvm-features --unset "$1" anon-timezone
    feat "$1"
    echo "\$ qvm-run -p -u root --service $1 qubes.PostInstall"
    timeout 400 qvm-run -p -u root --service "$1" qubes.PostInstall >/dev/null
    echo "[rc=$?]"
    echo "after qubes.PostInstall, qubesd not restarted:"
    feat "$1"
    timeout 180 qvm-shutdown --wait "$1" >/dev/null 2>&1
}
cleanup() {
    echo "=== RESTORE $(ts) ==="
    for q in r32-sa r32-ws r32-dvm r32-wst; do timeout 120 qvm-shutdown --wait "$q" >/dev/null 2>&1; done
    install_rpm "$STOCK"
    restart_qubesd
    echo "rpm -V qubes-core-admin-addon-whonix: $(rpm -V qubes-core-admin-addon-whonix && echo CLEAN)"
    run timedatectl set-timezone "$ORIG_TZ"
    timedatectl | grep 'Time zone'
    for q in r32-sa r32-ws r32-dvm r32-wst; do qvm-check -q "$q" 2>/dev/null && run qvm-remove -f "$q"; done
    echo "left: $(qvm-ls --raw-list | grep -c '^r32-') r32-* qubes"
    if [ "$WHONIX_GW_STATE" = Halted ]; then timeout 180 qvm-shutdown --wait sys-whonix >/dev/null 2>&1; fi
    echo "sys-whonix: $(qvm-ls --raw-data --fields STATE sys-whonix) (was $WHONIX_GW_STATE)"
    swaplog "END: stock 4.3.7-1.fc41 restored, rpm -V clean, dom0 timezone $ORIG_TZ, r32-* qubes removed"
    echo "=== END $(ts) ==="
}

echo "=== START $(ts) boot_id $BOOT ==="
rpm -q qubes-core-dom0 qubes-core-admin-client qubes-core-admin-addon-whonix xen
uname -r
sha256sum "$STOCK" "$PR" "$PYF"
ORIG_TZ=$(timedatectl show -p Timezone --value)
echo "dom0 timezone before: $ORIG_TZ"
WHONIX_GW_STATE=$(qvm-ls --raw-data --fields STATE sys-whonix)
xl info | grep free_memory
swaplog "START: add-on 4.3.7 stock vs PR #32 patch, throwaway qubes r32-*"
trap cleanup EXIT
trap 'exit 1' TERM INT

run timedatectl set-timezone America/New_York
timedatectl | grep 'Time zone'

echo "=== SETUP ==="
run qvm-clone whonix-workstation-18 r32-wst
run qvm-prefs r32-wst memory 500
run qvm-prefs r32-wst maxmem 800
run qvm-create -C AppVM -t r32-wst -l red --prop netvm= --prop memory=500 --prop maxmem=800 r32-ws
run qvm-create -C AppVM -t r32-wst -l red --prop netvm= --prop memory=500 --prop maxmem=800 --prop template_for_dispvms=True r32-dvm
run qvm-prefs r32-ws default_dispvm ''
run qvm-prefs r32-dvm default_dispvm ''

echo "=== BEFORE: stock 4.3.7-1.fc41 ==="
install_rpm "$STOCK"
restart_qubesd
echo "after qubesd restart (domain-load):"
feat r32-wst
fresh_install_path r32-wst
qdb r32-ws

echo "=== AFTER: 4.3.7 + PR #32 patch ==="
install_rpm "$PR"
restart_qubesd
echo "after qubesd restart (domain-load):"
feat r32-wst
feat r32-ws
fresh_install_path r32-wst
qdb r32-ws

echo "=== DISPOSABLE from r32-dvm ==="
echo "[disp:user]\$ qubesdb-read /qubes-timezone; echo qdb-rc=\$?; date"
timeout 300 qvm-run --dispvm=r32-dvm -p -u user 'qubesdb-read /qubes-timezone; echo qdb-rc=$?; date'
echo "[rc=$?]"

echo "=== STANDALONE created from r32-wst ==="
run qvm-create -C StandaloneVM -t r32-wst -l red --prop netvm= --prop memory=500 --prop maxmem=800 r32-sa
feat r32-sa
qdb r32-sa

echo "=== TEMPLATE SWITCH r32-ws -> fedora-44-xfce -> r32-wst ==="
run qvm-prefs r32-ws template fedora-44-xfce
feat r32-ws
qdb r32-ws
run qvm-prefs r32-ws template r32-wst
qdb r32-ws

echo "=== OPT-OUT: anon-timezone '' on r32-wst survives qubesd restart ==="
run qvm-features r32-wst anon-timezone ''
restart_qubesd
feat r32-wst
qdb r32-ws

echo "=== KICKSECURE: template-less qube with kicksecure=1 is skipped ==="
run qvm-features --unset r32-sa anon-timezone
run qvm-features r32-sa kicksecure 1
restart_qubesd
feat r32-sa
run qvm-features --unset r32-sa kicksecure
restart_qubesd
feat r32-sa
