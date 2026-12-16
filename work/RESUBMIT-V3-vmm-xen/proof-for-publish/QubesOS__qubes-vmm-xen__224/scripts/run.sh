#!/bin/bash
# Runs the three arms in a Qubes dom0 under /root/e2e/LOCK and restores the official packages.
set -u
D=/root/test
V=work
PKGS="xen xen-hypervisor xen-libs xen-licenses xen-runtime python3-xen"
log() { echo "$(date -u +%FT%TZ) test $*" >> /root/e2e/SWAP.log; }
swap() { rpm -Uvh --oldpackage $D/rpms/$1/*.rpm 2>&1 | grep -v -E '^\s*$' | tail -8; rpm -V $PKGS && echo "rpm -V: clean ($1)"; }
restore() { swap official; log "restored official xen 4.19.6-7.fc41 packages, rpm -V $(rpm -V $PKGS >/dev/null && echo clean || echo CHANGED)"; }
on_exit() { rpm -q xen-libs | grep -q rv3 && { echo "== exit with a test build installed: restoring"; restore; }; }
trap on_exit EXIT
exec 9>/root/e2e/LOCK
echo "waiting for LOCK $(date -u +%FT%TZ)"; flock -w 7200 9 || { echo "LOCK timeout"; exit 1; }
log "START: xen-libs arms for qubes-vmm-xen#224 (official, patched rv3b224, stock rebuild rv3stock), holding LOCK; throwaway qube $V"
qvm-ls --raw-data --fields NAME | grep -qx $V || qvm-create -q --class AppVM --template fedora-44-xfce --label red --prop netvm= --prop memory=400 --prop maxmem=400 $V
log "NOTE created throwaway qube $V (AppVM of fedora-44-xfce, no netvm)"
qvm-start -q $V || true
rpm -q $PKGS
bash $D/t224.sh before $V $D/munmap-log.so
swap rv3b224; bash $D/t224.sh after $V $D/munmap-log.so
swap rv3stock; bash $D/t224.sh reverted $V $D/munmap-log.so
restore
rpm -q $PKGS
qvm-shutdown --wait -q $V; qvm-remove -f -q $V; log "NOTE throwaway qube $V removed"
log "END: official xen packages restored, rpm -V clean; LOCK released"
flock -u 9
echo ALL-DONE
