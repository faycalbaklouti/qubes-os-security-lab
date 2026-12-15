#!/bin/bash
. /root/e2e/w2d/common.sh
ARM=$1
exec > >(tee $L/26d-$ARM.log) 2>&1
ids
echo "=== ARM: $ARM ($(rpm -q qubes-core-dom0)) ==="
run qubes-prefs default_dispvm
run grep -n -E 'admin.property.Get|DispVM' $POLICY
rmqube $P-scan $P-keep

marker() {
    qvm-check -q $1 2>/dev/null || return
    run qvm-prefs $1 template
    run timeout 900 qvm-run -p --no-gui $1 'cat /home/user/marker.txt'
    run qvm-shutdown --wait --timeout 180 $1
}

echo "--- Case D1: backup bk-m2 (named disposable with a missing disposable template), --ignore-missing ---"
mark
prestore /home/user/bk-m2 --ignore-missing
lsq
marker $P-keep
jpolicy
rmqube $P-scan $P-keep

if [ "$ARM" != stock-again ]; then
    echo "--- Case D2: backup bk-m2, --skip-broken ---"
    mark
    prestore /home/user/bk-m2 --skip-broken
    lsq
    marker $P-keep
    jpolicy
    rmqube $P-scan $P-keep
fi
lsq
echo "=== $ARM done $(date -u +%FT%TZ) ==="
