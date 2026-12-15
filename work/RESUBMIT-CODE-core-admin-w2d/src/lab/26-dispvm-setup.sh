#!/bin/bash
. /root/e2e/w2d/common.sh
exec > >(tee $L/26d-01-setup.log) 2>&1
ids
echo "=== SETUP (stock), on a system that has a default disposable template ==="
[ -f $PASS ] || echo backup-test-26 > $PASS
rmqube $P-scan $P-keep $P-olddvm
run qubes-prefs default_dispvm
run qubes-prefs default_dispvm default-dvm
run qubes-prefs default_dispvm
run qvm-create --class AppVM --template fedora-44-xfce --label red $P-olddvm
run qvm-prefs $P-olddvm template_for_dispvms True
run qvm-create --class DispVM --template $P-olddvm --label red $P-scan
run qvm-create --class AppVM --template fedora-44-xfce --label red $P-keep
run qvm-prefs $P-keep netvm ''
run timeout 900 qvm-run -p --no-gui $P-keep 'echo keep-data > /home/user/marker.txt && sync && cat /home/user/marker.txt'
run qvm-shutdown --wait --timeout 180 $P-keep
qvm-check -q $STORE 2>/dev/null || run qvm-create --class AppVM --template fedora-44-xfce --label red $STORE
run qvm-prefs $STORE netvm ''
run timeout 600 qvm-run -p --no-gui $STORE 'rm -rf /home/user/bk-m2 && mkdir -p /home/user/bk-m2 && echo started'
lsq
run qvm-backup --yes --no-compress --passphrase-file $PASS -d $STORE /home/user/bk-m2 $P-scan $P-keep
run qvm-run -p --no-gui $STORE 'ls -la /home/user/bk-m2'
rmqube $P-scan $P-keep $P-olddvm
lsq
echo "=== setup done $(date -u +%FT%TZ) ==="
