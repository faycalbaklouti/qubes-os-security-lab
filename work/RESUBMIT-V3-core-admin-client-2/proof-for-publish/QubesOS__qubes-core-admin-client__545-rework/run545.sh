#!/bin/bash
# Live check of QubesOS/qubes-core-admin-client#545 (4.3.36 backport) in a
# Qubes OS 4.3.2 dom0. usage: run545.sh setup | arms | cleanup
# setup: throwaway qube e2e-rv3cac2-vm with a 150 MiB file, a 150 MiB file in
#   dom0's home, backups (uncompressed and compressed), and copies repacked
#   without the second data chunk or with every file (control).
# arms: under /root/e2e/LOCK: stock 4.3.36, 4.3.36 + the fix, stock again;
#   each restores the truncated backups and the intact ones.
set -u
W=/var/tmp/rv3cac2
RPMS=/root/e2e/RV3CAC2/rpms
VM=e2e-rv3cac2-vm
LOGD=/root/e2e/RV3CAC2/logs
mkdir -p $LOGD
asuser() { runuser -u user -- bash -c "cd $W && $1"; }
stamp() { date -u +%FT%TZ; }

repack() { # repack <backup> <new> <file to drop or "">
    asuser "rm -rf x && mkdir x && tar -xif $1 -C x && tar -cf $2 -C x \$(tar -tif $1 | grep -v -x -F '${3:-NONE}') && rm -rf x"
    echo "$2: $(tar -tif $W/$2 | tr '\n' ' ')"
}

setup() {
    echo "### setup $(stamp) boot_id $(cat /proc/sys/kernel/random/boot_id)"
    rpm -q qubes-core-admin-client python3-qubesadmin qubes-core-dom0
    mkdir -p $W && chown user:user $W
    asuser "echo rv3cac2-test-passphrase > pass"
    qvm-create -q $VM --template fedora-44-xfce --label red \
        --property memory=400 --property maxmem=400 --property netvm=
    qvm-start -q $VM
    qvm-run -q -p $VM 'head -c 157286400 /dev/urandom > /home/user/blob && sha256sum /home/user/blob'
    qvm-shutdown -q --wait $VM
    asuser "head -c 157286400 /dev/urandom > /home/user/rv3cac2-blob && sha256sum /home/user/rv3cac2-blob"
    asuser "qvm-backup -q --no-compress -p pass -y vm.bk $VM >/dev/null && qvm-backup -q -p pass -y vm-c.bk $VM >/dev/null && qvm-backup -q --no-compress -p pass -y dom0.bk dom0 >/dev/null"
    repacks
}

repacks() {
    for b in vm.bk vm-c.bk dom0.bk; do echo "\$ tar -tif $b"; tar -tif $W/$b; done
    d=$(tar -tif $W/vm.bk | grep 'private.img.001.enc')
    dc=$(tar -tif $W/vm-c.bk | grep 'private.img.001.enc')
    h=$(tar -tif $W/dom0.bk | grep 'dom0-home/.*\.001\.enc')
    repack vm.bk vm-trunc.bk "$d"
    repack vm-c.bk vm-c-trunc.bk "$dc"
    repack dom0.bk dom0-trunc.bk "$h"
    repack vm.bk vm-repacked.bk ""
    ls -la $W
}

restore() { # restore <label> <backup> [args...]
    local label=$1 b=$2; shift 2
    local before after rc
    before=$(qvm-ls --raw-list | sort)
    echo "\$ qvm-backup-restore -p pass $* $b ${VMS:-}"
    asuser "echo y | timeout 300 qvm-backup-restore -p pass $* $b ${VMS:-}" > $LOGD/r-$ARM-$label.log 2>&1
    rc=$?
    grep -E 'Done\.|ERROR|rror|Failed|Unexpected|unable|unexpected end' $LOGD/r-$ARM-$label.log | grep -v '^ *File ' | tail -6 | sed 's/^/    /'
    echo "[$ARM] $label exit=$rc"
    after=$(qvm-ls --raw-list | sort)
    NEW=$(comm -13 <(echo "$before") <(echo "$after") | tr '\n' ' ')
}

remove_new() {
    for q in $NEW; do qvm-shutdown -q --wait --timeout 60 $q 2>/dev/null; qvm-remove -q -f $q && echo "removed restored qube $q"; done
}

check_home() { # check_home <label>
    local d
    for d in /home/user/home-restore-*; do
        [ -d "$d" ] || continue
        f=$(find "$d" -name rv3cac2-blob | head -1)
        if [ -n "$f" ]; then echo "    restored dom0 file: $(stat -c %s "$f") bytes $(sha256sum < "$f" | cut -c1-64)"; else echo "    restored dom0 file: missing"; fi
        rm -rf "$d"
    done
}

arm() { # arm <label> <rpm dir> <check contents: yes/no>
    ARM=$1
    echo; echo "##### ARM $ARM $(stamp)"
    rpm -Uvh --oldpackage --replacepkgs $RPMS/$2/*.rpm 2>&1 | grep -v '^Preparing\|^Updating\|^Cleaning\|^Verifying' | tail -3
    rpm -q qubes-core-admin-client python3-qubesadmin
    sha256sum /usr/lib/python3*/site-packages/qubesadmin/backup/restore.py
    restore vm-trunc vm-trunc.bk --rename-conflicting; remove_new
    restore vm-c-trunc vm-c-trunc.bk --rename-conflicting; remove_new
    VMS=dom0 restore dom0-trunc dom0-trunc.bk; check_home
    restore verify-vm vm.bk --verify-only
    restore verify-vm-c vm-c.bk --verify-only
    restore verify-dom0 dom0.bk --verify-only
    restore vm-repacked vm-repacked.bk --rename-conflicting
    if [ "$3" = yes ]; then
        for q in $NEW; do qvm-start -q $q && qvm-run -q -p $q 'sha256sum /home/user/blob' | sed "s/^/    $q: /"; done
    fi
    remove_new
    VMS=dom0 restore dom0 dom0.bk; check_home
    echo "##### ARM $ARM done $(stamp)"
}

arms() {
    exec 9>/root/e2e/LOCK
    flock 9
    echo "$(stamp) RESUBMIT-V3-core-admin-client-2 START: QubesOS/qubes-core-admin-client#545 live run; qubes-core-admin-client and python3-qubesadmin 4.3.36-1.rv3cac2bp545 (release4.3 plus the fix) installed for one arm, then the signed stock 4.3.36-1 RPMs reinstalled; throwaway qube $VM, scratch files in $W (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
    arm stock stock yes
    arm fix rv3cac2bp545 yes
    arm stock-again stock no
    rpm -q qubes-core-admin-client python3-qubesadmin
    rpm -V qubes-core-admin-client python3-qubesadmin; echo "rpm -V exit $?"
    echo "$(stamp) RESUBMIT-V3-core-admin-client-2 END: #545 arms done; $(rpm -q qubes-core-admin-client python3-qubesadmin | tr '\n' ' ') rpm -V exit $(rpm -V qubes-core-admin-client python3-qubesadmin >/dev/null; echo $?)" >> /root/e2e/SWAP.log
    flock -u 9
}

arms520() { # main's restore behaviour: 4.3.36 + #520 (31cea81), then + the fix
    exec 9>/root/e2e/LOCK
    flock 9
    echo "$(stamp) RESUBMIT-V3-core-admin-client-2 START: QubesOS/qubes-core-admin-client#545 live run 2; 4.3.36-1.rv3cac2bp520 (release4.3 plus core-admin-client commit 31cea81 from #520) and 4.3.36-1.rv3cac2bp545b (the same plus the fix) installed in turn, then the signed stock 4.3.36-1 RPMs reinstalled; throwaway qube $VM, scratch files in $W (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
    arm main-before rv3cac2bp520 no
    arm main-fix rv3cac2bp545b yes
    arm stock-again stock no
    rpm -q qubes-core-admin-client python3-qubesadmin
    rpm -V qubes-core-admin-client python3-qubesadmin; echo "rpm -V exit $?"
    echo "$(stamp) RESUBMIT-V3-core-admin-client-2 END: #545 live run 2 done; $(rpm -q qubes-core-admin-client python3-qubesadmin | tr '\n' ' ') rpm -V exit $(rpm -V qubes-core-admin-client python3-qubesadmin >/dev/null; echo $?)" >> /root/e2e/SWAP.log
    flock -u 9
}

dom0arm() { # dom0arm <label> <rpm dir>: the dom0-home cases only
    ARM=$1
    echo; echo "##### ARM $ARM (dom0 home) $(stamp)"
    rpm -Uvh --oldpackage --replacepkgs $RPMS/$2/*.rpm 2>&1 | grep -v '^Preparing\|^Updating\|^Cleaning\|^Verifying' | tail -3
    rpm -q qubes-core-admin-client python3-qubesadmin
    sha256sum /usr/lib/python3*/site-packages/qubesadmin/backup/restore.py
    VMS=dom0 restore dom0-trunc dom0-trunc.bk; check_home
    VMS=dom0 restore dom0 dom0.bk; check_home
    echo "##### ARM $ARM done $(stamp)"
}

dom0arms() {
    exec 9>/root/e2e/LOCK
    flock 9
    echo "$(stamp) RESUBMIT-V3-core-admin-client-2 START: QubesOS/qubes-core-admin-client#545 dom0-home cases; 4.3.36-1.rv3cac2bp545 installed for one arm, then the signed stock 4.3.36-1 RPMs reinstalled (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
    dom0arm stock stock
    dom0arm fix rv3cac2bp545
    dom0arm stock-again stock
    rpm -V qubes-core-admin-client python3-qubesadmin; echo "rpm -V exit $?"
    echo "$(stamp) RESUBMIT-V3-core-admin-client-2 END: #545 dom0-home cases done; $(rpm -q qubes-core-admin-client python3-qubesadmin | tr '\n' ' ') rpm -V exit $(rpm -V qubes-core-admin-client python3-qubesadmin >/dev/null; echo $?)" >> /root/e2e/SWAP.log
    flock -u 9
}

cleanup() {
    qvm-remove -q -f $VM 2>/dev/null; rm -rf $W /home/user/rv3cac2-blob /home/user/home-restore-*
    qvm-ls --raw-list | grep rv3cac2 || echo "no rv3cac2 qube left"
}

"$1" 2>&1 | tee $LOGD/run545-$1.log
