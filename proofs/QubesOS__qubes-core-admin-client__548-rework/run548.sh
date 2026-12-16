#!/bin/bash
# Live check of QubesOS/qubes-core-admin-client#548 (4.3.36 backport) in a
# Qubes OS 4.3.2 dom0. usage: run548.sh setup | arms | cleanup
# setup: three halted throwaway qubes; dom0:00_1f.3 assigned (required) to
#   e2e-rv3cac2-pci, a scratch loop device assigned (auto-attach) to
#   e2e-rv3cac2-blk, nothing to e2e-rv3cac2-sel. No qube is started.
# arms: under /root/e2e/LOCK: stock 4.3.36, 4.3.36 + the fix, stock again;
#   each runs the same listings.
set -u
W=/var/tmp/rv3cac2-548
RPMS=/root/e2e/RV3CAC2/rpms
SEL=e2e-rv3cac2-sel PCI=e2e-rv3cac2-pci BLK=e2e-rv3cac2-blk
PCIDEV=dom0:00_1f.3
LOGD=/root/e2e/RV3CAC2/logs
mkdir -p $LOGD
stamp() { date -u +%FT%TZ; }
loopdev() { losetup -j $W/blk.img | cut -d: -f1 | sed 's|/dev/||'; }

setup() {
    echo "### setup $(stamp) boot_id $(cat /proc/sys/kernel/random/boot_id)"
    rpm -q qubes-core-admin-client python3-qubesadmin qubes-core-dom0
    mkdir -p $W && truncate -s 16M $W/blk.img && losetup -f $W/blk.img
    for q in $SEL $PCI $BLK; do
        qvm-create -q $q --template fedora-44-xfce --label red --property netvm=
    done
    sleep 5
    qvm-pci assign --required $PCI $PCIDEV
    qvm-block assign $BLK dom0:$(loopdev)
    echo "loop device: $(loopdev)"
    qvm-pci ls $PCI; qvm-block ls $BLK
}

run() { echo "\$ $*"; "$@" 2>&1; echo "[exit $?]"; }

listings() {
    run qvm-pci ls -s $SEL
    run qvm-block ls -s $SEL
    run qvm-pci ls -s $PCI
    run qvm-block ls -s $BLK
    run qvm-pci ls -s $SEL $PCI
    echo "\$ qvm-pci ls -s dom0 | grep -F rv3cac2"; qvm-pci ls -s dom0 | grep -F rv3cac2
    echo "\$ qvm-block ls -s dom0 | grep -F rv3cac2"; qvm-block ls -s dom0 | grep -F rv3cac2
    echo "\$ qvm-pci ls -s | grep -F rv3cac2"; qvm-pci ls -s | grep -F rv3cac2
    echo "\$ qvm-pci ls | grep -F rv3cac2 (expect nothing: plain ls shows no assignments)"; qvm-pci ls | grep -F rv3cac2
    echo "\$ qvm-pci ls | wc -l"; qvm-pci ls | wc -l
    echo "\$ qvm-block ls | wc -l"; qvm-block ls | wc -l
}

arm() { # arm <label> <rpm dir>
    echo; echo "##### ARM $1 $(stamp)"
    rpm -Uvh --oldpackage --replacepkgs $RPMS/$2/*.rpm 2>&1 | grep -v '^Preparing\|^Updating\|^Cleaning\|^Verifying' | tail -3
    rpm -q qubes-core-admin-client python3-qubesadmin
    sha256sum /usr/lib/python3*/site-packages/qubesadmin/tools/qvm_device.py
    listings > $LOGD/l548-$1.log
    cat $LOGD/l548-$1.log
    echo "##### ARM $1 done $(stamp)"
}

arms() {
    exec 9>/root/e2e/LOCK
    flock 9
    echo "$(stamp) RESUBMIT-V3-core-admin-client-2 START: QubesOS/qubes-core-admin-client#548 live run; qubes-core-admin-client and python3-qubesadmin 4.3.36-1.rv3cac2bp548 (release4.3 plus the fix) installed for one arm, then the signed stock 4.3.36-1 RPMs reinstalled; halted throwaway qubes $SEL $PCI $BLK (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
    arm stock stock
    arm fix rv3cac2bp548
    arm stock-again stock
    rpm -q qubes-core-admin-client python3-qubesadmin
    rpm -V qubes-core-admin-client python3-qubesadmin; echo "rpm -V exit $?"
    echo "$(stamp) RESUBMIT-V3-core-admin-client-2 END: #548 arms done; $(rpm -q qubes-core-admin-client python3-qubesadmin | tr '\n' ' ') rpm -V exit $(rpm -V qubes-core-admin-client python3-qubesadmin >/dev/null; echo $?)" >> /root/e2e/SWAP.log
    flock -u 9
    echo "### diff stock fix"; diff $LOGD/l548-stock.log $LOGD/l548-fix.log
    echo "### diff stock stock-again"; diff $LOGD/l548-stock.log $LOGD/l548-stock-again.log && echo same
}

cleanup() {
    qvm-pci unassign $PCI $PCIDEV 2>/dev/null
    [ -n "$(loopdev)" ] && qvm-block unassign $BLK dom0:$(loopdev) 2>/dev/null
    for q in $SEL $PCI $BLK; do qvm-remove -q -f $q; done
    for d in $(loopdev); do losetup -d /dev/$d; done
    rm -rf $W
    qvm-ls --raw-list | grep rv3cac2 || echo "no rv3cac2 qube left"
}

"$1" 2>&1 | tee $LOGD/run548-$1.log
