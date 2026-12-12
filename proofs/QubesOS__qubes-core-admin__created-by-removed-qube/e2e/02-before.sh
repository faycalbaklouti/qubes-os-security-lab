#!/bin/bash
# BEFORE: stock qubes-core-dom0-4.3.53-1.fc41
. /root/e2e/sec-track-b-9963/common.sh
exec > >(tee $L/02-before.log) 2>&1
ids
run sha256sum /usr/lib/python3.13/site-packages/qubes/vm/dispvm.py /usr/lib/python3.13/site-packages/qubes/ext/admin.py /usr/lib/python3.13/site-packages/qubes/ext/gui.py
run qvm-tags e2e-9963-dvm list
for v in $(qvm-ls --raw-data --fields NAME,TEMPLATE | awk -F"|" '$2=="e2e-9963-dvm"{print $1}'); do run qvm-remove -f $v; done
echo "=== BEFORE (stock qubes-core-dom0) ==="
echo "--- Case 1a: named DispVM from the restored template (#9963, #8618) ---"
sleep 1; T=$(date '+%F %T'); sleep 1
run qvm-create --class DispVM --template e2e-9963-dvm --label red e2e-9963-named
run qvm-check e2e-9963-named
jsince "$T"
echo "--- Case 1b: unnamed DispVM via qvm-run --dispvm (#9963) ---"
sleep 1; T=$(date '+%F %T'); sleep 1
run timeout 300 qvm-run -p --dispvm=e2e-9963-dvm 'echo ok'
jsince "$T"
echo "--- Case 1c: admin.vm.CreateDisposable, tags of the new disposable ---"
sleep 1; T=$(date '+%F %T'); sleep 1
create_disposable_tags e2e-9963-dvm
jsince "$T"
echo "--- Case 2: qvm-tags add created-by-<removed qube> (#9256) ---"
qvm-check -q e2e-9963-tagvm 2>/dev/null && run qvm-remove -f e2e-9963-tagvm
run qvm-create --class AppVM --template fedora-44-xfce --label red e2e-9963-tagvm
run qvm-tags e2e-9963-tagvm list
sleep 1; T=$(date '+%F %T'); sleep 1
run qvm-tags e2e-9963-tagvm add created-by-disp-backup-restore
run qvm-tags e2e-9963-tagvm list
jsince "$T"
run qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE
echo "=== BEFORE done $(date -u +%FT%TZ) ==="
