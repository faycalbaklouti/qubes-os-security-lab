#!/bin/bash
# Stock qubes-core-dom0: make e2e-9963-dvm a disposable template that was
# restored in paranoid mode, so it carries created-by-disp-backup-restore
. /root/e2e/sec-track-b-9963/common.sh
exec > >(tee $L/01-setup.log) 2>&1
ids
run fuser -v /root/e2e/LOCK
run xl list
run xl info free_memory
echo "=== SETUP (stock) ==="
T0=$(date '+%F %T')
for v in e2e-9963-tagvm e2e-9963-bkstore e2e-9963-dvm; do qvm-check -q $v 2>/dev/null && run qvm-remove -f $v; done
run qvm-create --class AppVM --template fedora-44-xfce --label red e2e-9963-dvm
run qvm-prefs e2e-9963-dvm template_for_dispvms True
run qvm-tags e2e-9963-dvm add e2e-keep-tag
run qvm-tags e2e-9963-dvm list
printf 'e2e-9963-test-passphrase\n' > $W/pass
# backup store qube: qvm-backup-restore --paranoid-mode needs -d <vm>
run qvm-create --class AppVM --template fedora-44-xfce --label red e2e-9963-bkstore
run timeout 300 qvm-run -p e2e-9963-bkstore 'mkdir -p /home/user/bk && echo started'
run qvm-backup --yes --no-compress --passphrase-file $W/pass -d e2e-9963-bkstore /home/user/bk e2e-9963-dvm
run qvm-run -p e2e-9963-bkstore 'ls -la /home/user/bk'
BK=/home/user/bk/$(qvm-run -p e2e-9963-bkstore 'ls -1 /home/user/bk | head -1')
run qvm-remove -f e2e-9963-dvm
# the lab dom0 has no logged-in GUI session (lightdm greeter only), so start
# the GUI daemon for the restore DispVM on :0 ourselves
(
  export DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0
  for n in $(seq 1 600); do
    if qvm-check -q --running disp-backup-restore 2>/dev/null; then
      qvm-start-daemon disp-backup-restore >> $L/01-guid-for-restore-dispvm.log 2>&1
      break
    fi
    sleep 1
  done
) &
for i in 1 2; do
  run xl info free_memory
  echo "### restore attempt $i"
  run timeout 1200 qvm-backup-restore --verbose --paranoid-mode --auto-close -d e2e-9963-bkstore --passphrase-file $W/pass "$BK"
  qvm-check -q e2e-9963-dvm 2>/dev/null && break
  qvm-check -q disp-backup-restore 2>/dev/null && run qvm-kill disp-backup-restore
  sleep 30
done
run qvm-shutdown --wait --timeout 120 e2e-9963-bkstore
run qvm-tags e2e-9963-dvm list
run qvm-prefs e2e-9963-dvm template_for_dispvms
run qvm-check disp-backup-restore
run qvm-create --class AppVM --template fedora-44-xfce --label red e2e-9963-tagvm
jsince "$T0"
echo "=== setup done $(date -u +%FT%TZ) ==="
