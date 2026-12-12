#!/bin/bash
# run as: flock /root/e2e/LOCK bash 03-after.sh
# swap to the fix9963v2 RPM, AFTER + regression cases, clean up, revert to stock
. /root/e2e/sec-track-b-9963/common.sh
exec > >(tee $L/03-swap-after-regression-revert.log) 2>&1
STOCK=$W/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
FIX=$W/rpms/qubes-core-dom0-4.3.53-1.fix9963v2.fc41.noarch.rpm
PY=/usr/lib/python3.13/site-packages/qubes
REVERTED=0
SWAPPED=0
revert() {
  [ $SWAPPED = 1 ] || return
  [ $REVERTED = 1 ] && return
  REVERTED=1
  echo "=== REVERT to stock qubes-core-dom0-4.3.53-1.fc41 ==="
  run rpm -Uvh --oldpackage $STOCK
  run rpm -q qubes-core-dom0
  run systemctl restart qubesd
  sleep 3
  run systemctl is-active qubesd
  run sha256sum $PY/vm/dispvm.py $PY/ext/admin.py $PY/ext/gui.py
  run rpm -V qubes-core-dom0
  echo "$(date -u +%FT%TZ) sec-track-b-9963 END   qubes-core-dom0 reverted to $(rpm -q qubes-core-dom0); rpm -V output lines: $(rpm -V qubes-core-dom0 | wc -l)" >> /root/e2e/SWAP.log
  run tail -3 /root/e2e/SWAP.log
}
trap revert EXIT
ids
run fuser -v /root/e2e/LOCK
run xl list
run sha256sum $STOCK $FIX
run rpm -K $STOCK
echo "--- other lanes: qube creation in progress? ---"
run pgrep -af "qvm-create|qvm-clone|qvm-template|qvm-backup-restore|qubes-dom0-update|dnf"
if pgrep -f "qvm-create|qvm-clone|qvm-template|qvm-backup-restore|qubes-dom0-update" >/dev/null; then echo "ABORT: another lane is creating qubes"; exit 3; fi
echo "--- pre-swap rpm -V (stock baseline) ---"
run rpm -V qubes-core-dom0
echo "$(date -u +%FT%TZ) sec-track-b-9963 START qubes-core-dom0 $(rpm -q qubes-core-dom0) -> 4.3.53-1.fix9963v2 (v4.3.53 + fix-9963 2-commit runtime diff)" >> /root/e2e/SWAP.log
echo "=== INSTALL PATCHED ==="
SWAPPED=1
run rpm -Uvh $FIX
run rpm -q qubes-core-dom0
run sha256sum $PY/vm/dispvm.py $PY/ext/admin.py $PY/ext/gui.py
run systemctl restart qubesd
sleep 3
run systemctl is-active qubesd
run qvm-tags e2e-9963-dvm list
echo "--- leftovers from the BEFORE run (disposables half-created by stock qubesd) ---"
run qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE
for v in $(qvm-ls --raw-data --fields NAME,TEMPLATE | awk -F"|" '$2=="e2e-9963-dvm"{print $1}'); do run qvm-remove -f $v; done
echo "=== AFTER (patched) ==="
echo "--- Case 1a: named DispVM from the restored template (#9963, #8618) ---"
sleep 1; T=$(date '+%F %T'); sleep 1
run qvm-create --class DispVM --template e2e-9963-dvm --label red e2e-9963-named
run qvm-tags e2e-9963-named list
jsince "$T"
run qvm-remove -f e2e-9963-named
echo "--- Case 1b: unnamed DispVM via qvm-run --dispvm (#9963) ---"
sleep 1; T=$(date '+%F %T'); sleep 1
run timeout 600 qvm-run -p --dispvm=e2e-9963-dvm 'echo ok'
sleep 5
run qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE --class DispVM
jsince "$T"
echo "--- Case 1c: admin.vm.CreateDisposable, tags of the new disposable ---"
sleep 1; T=$(date '+%F %T'); sleep 1
create_disposable_tags e2e-9963-dvm
jsince "$T"
echo "--- Case 2: qvm-tags add created-by-<removed qube> (#9256) ---"
run qvm-create --class AppVM --template fedora-44-xfce --label red e2e-9963-tagvm2
sleep 1; T=$(date '+%F %T'); sleep 1
run qvm-tags e2e-9963-tagvm2 add created-by-disp-backup-restore
run qvm-tags e2e-9963-tagvm2 list
run qvm-prefs e2e-9963-tagvm2 guivm
jsince "$T"
echo "--- Case 3: regression, existing creator with tag-created-vm-with + set-created-guivm ---"
sleep 1; T=$(date '+%F %T'); sleep 1
run qvm-create --class AppVM --template fedora-44-xfce --label red e2e-9963-guivm
run qvm-create --class AppVM --template fedora-44-xfce --label red e2e-9963-creator
run qvm-features e2e-9963-creator tag-created-vm-with e2e-propagated-tag
run qvm-features e2e-9963-creator set-created-guivm e2e-9963-guivm
run qvm-create --class AppVM --template fedora-44-xfce --label red e2e-9963-child
run qvm-prefs e2e-9963-child guivm
run qvm-tags e2e-9963-child add created-by-e2e-9963-creator
run qvm-tags e2e-9963-child list
run qvm-prefs e2e-9963-child guivm
jsince "$T"
echo "=== CLEANUP ==="
for v in e2e-9963-named e2e-9963-child e2e-9963-creator e2e-9963-guivm e2e-9963-tagvm2 e2e-9963-tagvm e2e-9963-dvm e2e-9963-bkstore; do
  qvm-check -q $v 2>/dev/null || continue
  run qvm-kill $v
  run qvm-remove -f $v
done
run qvm-ls --raw-data --fields NAME,CLASS,STATE
revert
echo "=== AFTER done $(date -u +%FT%TZ) ==="
