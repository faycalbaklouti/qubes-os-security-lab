#!/bin/bash
# Live check of QubesOS/qubes-core-admin-client#543 (4.3.36 backport) in a
# Qubes OS 4.3.2 dom0. usage: run543.sh setup | arms | cleanup
# setup: storage qube, source qube e2e-rv3cac2-src1 tagged backup-restore-mgmt
#   and e2e-rv3cac2-src2 without it, both backed up to the storage qube, then
#   removed; a disposable template for the restore (1200 MiB).
# arms: under /root/e2e/LOCK, with management_dispvm set to that template:
#   stock 4.3.36, 4.3.36 + the fix, stock again; each restores the backup in
#   paranoid mode and checks the restored qubes' tags and admin.vm.List.
set -u
STORE=e2e-rv3cac2-store
SRC1=e2e-rv3cac2-src1
SRC2=e2e-rv3cac2-src2
MGMT=e2e-rv3cac2-mgmtdvm
TPL=e2e-rv3cac2-tpl
RPMS=/root/e2e/RV3CAC2/rpms
LOGD=/root/e2e/RV3CAC2/logs
PASS=/var/tmp/rv3cac2-543-pass
mkdir -p $LOGD
stamp() { date -u +%FT%TZ; }

setup() {
    echo "### setup $(stamp) boot_id $(cat /proc/sys/kernel/random/boot_id)"
    rpm -q qubes-core-admin-client python3-qubesadmin qubes-core-dom0
    echo rv3cac2-test-passphrase > $PASS; chown user:user $PASS
    for q in $STORE $SRC1 $SRC2; do
        qvm-create -q $q --template fedora-44-xfce --label red \
            --property memory=400 --property maxmem=400 --property netvm=
    done
    qvm-create -q $MGMT --template fedora-44-xfce --label red \
        --property memory=1200 --property maxmem=1200 --property netvm= \
        --property template_for_dispvms=True
    qvm-tags $SRC1 add backup-restore-mgmt
    echo "tags of $SRC1: $(qvm-tags $SRC1 list | tr '\n' ' ')"
    echo "tags of $SRC2: $(qvm-tags $SRC2 list | tr '\n' ' ')"
    qvm-start -q $STORE
    qvm-run -q $STORE 'mkdir -p /home/user/bk'
    runuser -u user -- qvm-backup -q -p $PASS -y -d $STORE /home/user/bk $SRC1 $SRC2 >/dev/null
    qvm-run -q -p $STORE 'ls -l /home/user/bk'
    qvm-remove -q -f $SRC1 $SRC2
}

mktpl() { # template for the restore disposable, with qvm-backup-restore in it
    qvm-clone -q fedora-44-xfce $TPL
    # no network for the template here: signed fc44 RPMs from yum.qubes-os.org, copied in
    tar cf - -C /root/e2e/RV3CAC2/fc44 . | qvm-run -q --pass-io -u root $TPL 'mkdir -p /tmp/p && tar xf - -C /tmp/p && rpm -K /tmp/p/*.rpm && rpm -i /tmp/p/*.rpm; rpm -q qubes-core-admin-client python3-qubesadmin scrypt qubes-rpm-oxide; command -v qvm-backup-restore'
    qvm-shutdown -q --wait $TPL
    qvm-prefs $MGMT template $TPL
    echo "$MGMT template: $(qvm-prefs $MGMT template)"
}

arm() { # arm <label> <rpm dir>
    local ARM=$1 bk
    echo; echo "##### ARM $ARM $(stamp)"
    rpm -Uvh --oldpackage --replacepkgs $RPMS/$2/*.rpm 2>&1 | grep -v '^Preparing\|^Updating\|^Cleaning\|^Verifying' | tail -3
    rpm -q qubes-core-admin-client python3-qubesadmin
    sha256sum /usr/lib/python3*/site-packages/qubesadmin/backup/dispvm.py
    bk=/home/user/bk/$(qvm-run -q -p $STORE 'ls /home/user/bk' | head -1)
    echo "(as root in dom0) \$ qvm-backup-restore --paranoid-mode --auto-close -p pass -d $STORE $bk"
    echo y | timeout 600 qvm-backup-restore --paranoid-mode --auto-close -p $PASS -d $STORE $bk > $LOGD/r543-$ARM.log 2>&1
    echo "[$ARM] restore exit=$?"
    grep -E 'Done\.|rror|Failed|refused' $LOGD/r543-$ARM.log | tail -4 | sed 's/^/    /'
    for q in $SRC1 $SRC2; do
        echo "[$ARM] tags of restored $q: $(qvm-tags $q list 2>&1 | tr '\n' ' ')"
    done
    echo "[$ARM] qubes with tag backup-restore-mgmt: $(qvm-ls --raw-data --fields name,tags | grep -w backup-restore-mgmt | cut -d'|' -f1 | tr '\n' ' ')"
    for q in $SRC1 $SRC2; do
        qvm-start -q $q
        echo "[$ARM] from restored $q: qrexec-client-vm dom0 admin.vm.List =>"
        qvm-run -q -p $q 'qrexec-client-vm dom0 admin.vm.List 2>&1 | head -3' | sed 's/^/    /'
        qvm-shutdown -q --wait $q
        qvm-remove -q -f $q
    done
    echo "[$ARM] leftover restore tags on $STORE: $(qvm-tags $STORE list | grep backup-restore | tr '\n' ' ')"
    qvm-tags $STORE del backup-restore-storage 2>/dev/null && echo "[$ARM] removed the leftover backup-restore-storage tag from $STORE (this change covers restored qubes only)"
    echo "##### ARM $ARM done $(stamp)"
}

arms() {
    exec 9>/root/e2e/LOCK
    echo "waiting for /root/e2e/LOCK $(stamp)"
    flock -w 5400 9 || { echo "no LOCK after 90 min $(stamp)"; exit 3; }
    echo "got /root/e2e/LOCK $(stamp)"
    OLD=$(qubes-prefs management_dispvm)
    echo "$(stamp) RESUBMIT-V3-core-admin-client-2 START: QubesOS/qubes-core-admin-client#543 live run; qubes-core-admin-client and python3-qubesadmin 4.3.36-1.rv3cac2bp543 (release4.3 plus the fix) installed for one arm, then the signed stock 4.3.36-1 RPMs reinstalled; management_dispvm set to $MGMT during the run, then back to $OLD; throwaway qubes e2e-rv3cac2-* (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
    qubes-prefs management_dispvm $MGMT
    echo "management_dispvm: $OLD -> $(qubes-prefs management_dispvm)"
    arm stock stock
    arm fix rv3cac2bp543
    arm stock-again stock
    if [ -n "$OLD" ]; then qubes-prefs management_dispvm "$OLD"; else qubes-prefs -D management_dispvm; fi
    echo "management_dispvm restored: '$(qubes-prefs management_dispvm)' (before the run: '$OLD')"
    rpm -q qubes-core-admin-client python3-qubesadmin
    rpm -V qubes-core-admin-client python3-qubesadmin; echo "rpm -V exit $?"
    echo "$(stamp) RESUBMIT-V3-core-admin-client-2 END: #543 arms done; management_dispvm $(qubes-prefs management_dispvm); $(rpm -q qubes-core-admin-client python3-qubesadmin | tr '\n' ' ') rpm -V exit $(rpm -V qubes-core-admin-client python3-qubesadmin >/dev/null; echo $?)" >> /root/e2e/SWAP.log
    flock -u 9
}

cleanup() {
    qvm-shutdown -q --wait $STORE 2>/dev/null
    for q in $SRC1 $SRC2 $STORE $MGMT $TPL; do qvm-remove -q -f $q 2>/dev/null; done
    rm -f $PASS
    qvm-ls --raw-list | grep rv3cac2 || echo "no rv3cac2 qube left"
}

"$1" 2>&1 | tee $LOGD/run543-$1.log
