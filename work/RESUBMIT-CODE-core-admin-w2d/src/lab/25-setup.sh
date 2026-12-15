#!/bin/bash
# Stock qubes-core-dom0: make a disposable template that was restored in
# paranoid mode, so it carries created-by-disp-backup-restore
. /root/e2e/w2d/common.sh
exec > >(tee $L/25-01-setup.log) 2>&1
ids
run xl info free_memory
echo "=== SETUP (stock) ==="
mark
rmqube $P-named-disp $P-plain $P-office-dvm
run qvm-create --class AppVM --template fedora-44-xfce --label red $P-office-dvm
run qvm-prefs $P-office-dvm template_for_dispvms True
run qvm-tags $P-office-dvm add keep-me
run qvm-tags $P-office-dvm list
qvm-check -q $STORE 2>/dev/null || run qvm-create --class AppVM --template fedora-44-xfce --label red $STORE
run qvm-prefs $STORE netvm ''
run timeout 600 qvm-run -p --no-gui $STORE 'rm -rf /home/user/bk-dvm && mkdir -p /home/user/bk-dvm && echo started'
run qvm-backup --yes --no-compress --passphrase-file $PASS -d $STORE /home/user/bk-dvm $P-office-dvm
run qvm-run -p --no-gui $STORE 'ls -la /home/user/bk-dvm'
run qvm-remove -f $P-office-dvm
for i in 1 2; do
    echo "### paranoid mode restore, attempt $i"
    prestore /home/user/bk-dvm
    qvm-check -q $P-office-dvm 2>/dev/null && break
    sleep 20
done
run qvm-tags $P-office-dvm list
run qvm-prefs $P-office-dvm template_for_dispvms
run qvm-check disp-backup-restore
run qvm-create --class AppVM --template fedora-44-xfce --label red $P-plain
jqubesd
lsq
echo "=== setup done $(date -u +%FT%TZ) ==="
