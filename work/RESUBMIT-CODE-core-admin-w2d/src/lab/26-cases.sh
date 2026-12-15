#!/bin/bash
# usage: 26-cases.sh <arm name> <full|short>
# Paranoid mode restores with the installed qubes-core-dom0; "full" adds the
# checks of behaviour that must stay the same.
. /root/e2e/w2d/common.sh
ARM=$1
MODE=${2:-full}
exec > >(tee $L/26-$ARM.log) 2>&1
ids
echo "=== ARM: $ARM ($(rpm -q qubes-core-dom0)) ==="
run grep -n -E 'admin.property.Get|Allow checking' $POLICY
rmqube $P-scan $P-work $P-keep

# probe <service+argument> <target>: one call from the tagged probe qube
probe() {
    run timeout 120 qvm-run -p --no-gui $P-probe "qrexec-client-vm $2 $1 </dev/null | tr '\\0' ' '; echo; echo qrexec-client-vm exit \${PIPESTATUS[0]}"
}

# marker <qube>: start a restored qube and read the file written before the backup
marker() {
    qvm-check -q $1 2>/dev/null || return
    run qvm-prefs $1 template
    run timeout 900 qvm-run -p --no-gui $1 'cat /home/user/marker.txt'
    run qvm-shutdown --wait --timeout 180 $1
}

echo "--- Probe: the calls, made from a qube tagged like the restore disposable ---"
mark
run qvm-tags $P-probe add backup-restore-mgmt
probe admin.property.Get+default_template dom0
probe admin.property.Get+default_dispvm dom0
probe admin.property.Get+default_netvm dom0
probe admin.property.Get+clockvm dom0
probe admin.vm.property.Get+provides_network $STORE
probe admin.vm.property.Get+netvm $STORE
probe admin.vm.notes.Get $STORE
run qvm-tags $P-probe del backup-restore-mgmt
jpolicy
echo "### policy daemon errors since the probe started:"
journalctl -u qubes-qrexec-policy-daemon --since "$T" --no-pager -o short-iso 2>&1 | grep -i -E 'error|exception|invalid|traceback' | grep -v denied
echo "### (end)"

echo "--- Case 1: backup bk-m1 (app qube with a missing template), --ignore-missing ---"
mark
prestore /home/user/bk-m1 --ignore-missing
lsq
marker $P-work
jpolicy
rmqube $P-scan $P-work $P-keep

if [ "$MODE" = full ]; then
    echo "--- Case 2: backup bk-m1, --skip-broken ---"
    mark
    prestore /home/user/bk-m1 --skip-broken
    lsq
    jpolicy
    rmqube $P-scan $P-work $P-keep

    echo "--- Case 3: backup bk-m2 (named disposable with a missing disposable template), --skip-broken ---"
    mark
    prestore /home/user/bk-m2 --skip-broken
    lsq
    marker $P-keep
    jpolicy
    rmqube $P-scan $P-work $P-keep

    echo "--- Case 4: backup bk-m2, --ignore-missing ---"
    mark
    prestore /home/user/bk-m2 --ignore-missing
    lsq
    jpolicy
    rmqube $P-scan $P-work $P-keep

    echo "--- Keep 1: backup bk-k (every template exists), paranoid mode ---"
    mark
    prestore /home/user/bk-k
    lsq
    jpolicy
    rmqube $P-scan $P-work $P-keep

    echo "--- Keep 2: backup bk-m1, normal restore in dom0 with --ignore-missing ---"
    mark
    BK=/home/user/bk-m1/$(qvm-run -p --no-gui $STORE 'ls -1 /home/user/bk-m1 | head -1')
    run timeout 1500 qvm-backup-restore --verbose --ignore-missing -d $STORE --passphrase-file $PASS "$BK"
    lsq
    qvm-check -q $P-work 2>/dev/null && run qvm-prefs $P-work template
    jpolicy
    rmqube $P-scan $P-work $P-keep
fi
lsq
echo "=== $ARM done $(date -u +%FT%TZ) ==="
