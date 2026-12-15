#!/bin/bash
# Stock qubes-core-dom0: make three backups in the backup store qube.
#   bk-m1: an app qube whose template is then removed, plus an ordinary app qube
#   bk-m2: a named disposable whose disposable template is then removed,
#          plus the same ordinary app qube
#   bk-k:  only the ordinary app qube (every template exists at restore time)
. /root/e2e/w2d/common.sh
exec > >(tee $L/26-01-setup.log) 2>&1
ids
run xl info free_memory
echo "=== SETUP (stock) ==="
rmqube $P-scan $P-work $P-keep $P-olddvm $P-oldtpl $P-probe
run qvm-clone fedora-44-xfce $P-oldtpl
run qvm-create --class AppVM --template $P-oldtpl --label red $P-work
run qvm-prefs $P-work netvm ''
run timeout 900 qvm-run -p --no-gui $P-work 'echo work-data > /home/user/marker.txt && sync && cat /home/user/marker.txt'
run qvm-shutdown --wait --timeout 180 $P-work
run qvm-create --class AppVM --template fedora-44-xfce --label red $P-olddvm
run qvm-prefs $P-olddvm template_for_dispvms True
run qvm-create --class DispVM --template $P-olddvm --label red $P-scan
run qvm-create --class AppVM --template fedora-44-xfce --label red $P-keep
run qvm-prefs $P-keep netvm ''
run timeout 900 qvm-run -p --no-gui $P-keep 'echo keep-data > /home/user/marker.txt && sync && cat /home/user/marker.txt'
run qvm-shutdown --wait --timeout 180 $P-keep
qvm-check -q $STORE 2>/dev/null || run qvm-create --class AppVM --template fedora-44-xfce --label red $STORE
run qvm-prefs $STORE netvm ''
run timeout 600 qvm-run -p --no-gui $STORE 'rm -rf /home/user/bk-m1 /home/user/bk-m2 /home/user/bk-k && mkdir -p /home/user/bk-m1 /home/user/bk-m2 /home/user/bk-k && echo started'
lsq
run qvm-backup --yes --no-compress --passphrase-file $PASS -d $STORE /home/user/bk-m1 $P-work $P-keep
run qvm-backup --yes --no-compress --passphrase-file $PASS -d $STORE /home/user/bk-m2 $P-scan $P-keep
run qvm-backup --yes --no-compress --passphrase-file $PASS -d $STORE /home/user/bk-k $P-keep
run qvm-run -p --no-gui $STORE 'ls -la /home/user/bk-m1 /home/user/bk-m2 /home/user/bk-k'
rmqube $P-scan $P-work $P-keep $P-olddvm $P-oldtpl
run qvm-create --class AppVM --template fedora-44-xfce --label red $P-probe
run qvm-prefs $P-probe netvm ''
run timeout 600 qvm-run -p --no-gui $P-probe 'echo started'
run qubes-prefs default_template
run qubes-prefs default_dispvm
lsq
echo "=== setup done $(date -u +%FT%TZ) ==="
