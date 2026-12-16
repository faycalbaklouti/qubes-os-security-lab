#!/bin/bash
# Repeats the reverted arm once, with rpm -V of the official packages recorded first.
set -u
D=/root/test
V=work
PKGS="xen xen-hypervisor xen-libs xen-licenses xen-runtime python3-xen"
log() { echo "$(date -u +%FT%TZ) test $*" >> /root/e2e/SWAP.log; }
exec 9>/root/e2e/LOCK
flock -w 3600 9 || { echo "LOCK timeout"; exit 1; }
log "START: rerun of the reverted arm (rv3stock) for qubes-vmm-xen#224, holding LOCK; throwaway qube $V"
echo "== rpm -V with the official packages installed, before any swap:"; rpm -q xen-libs; rpm -V $PKGS; echo "== /etc/xen/xl.conf mtime: $(stat -c %y /etc/xen/xl.conf)"
qvm-create -q --class AppVM --template fedora-44-xfce --label red --prop netvm= --prop memory=400 --prop maxmem=400 $V
qvm-start -q $V
rpm -Uvh --oldpackage $D/rpms/rv3stock/*.rpm >/dev/null 2>&1
bash $D/t224.sh reverted-rerun $V $D/munmap-log.so
rpm -Uvh --oldpackage $D/rpms/official/*.rpm >/dev/null 2>&1
rpm -q $PKGS
echo "== rpm -V after restoring:"; rpm -V $PKGS
qvm-shutdown --wait -q $V; qvm-remove -f -q $V
log "END: official xen 4.19.6-7.fc41 packages restored (rpm -V as before the run), throwaway qube $V removed; LOCK released"
flock -u 9
echo ALL-DONE
