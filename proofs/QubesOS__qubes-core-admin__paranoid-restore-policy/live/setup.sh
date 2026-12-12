#!/bin/bash
# qubes-issues#8481 live E2E: setup (qubes + two backups). Run in dom0 as root.
set -x
cd /root/e2e/sec-track-c-8481 || exit 1
echo "== $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) KSM=$(cat /sys/kernel/mm/ksm/run)"
rpm -q qubes-core-dom0 qubes-core-admin-client python3-qubesadmin qubes-core-qrexec-dom0 qubes-release
printf 'e2e-8481-pass\n' > pass
chmod 600 pass

qvm-clone debian-13-xfce e2e-8481-tpl
qvm-create --class AppVM --template e2e-8481-tpl --label green --prop netvm= e2e-8481-app
qvm-notes e2e-8481-app --set "$(printf 'e2e-8481 app notes line 1\nline 2')"
qvm-run -p --no-gui e2e-8481-app 'echo marker-app-8481 > /home/user/marker-app.txt; sync; cat /home/user/marker-app.txt'
qvm-shutdown --wait e2e-8481-app

qvm-create --class DispVM --template default-dvm --label orange --prop netvm= e2e-8481-ndisp
qvm-notes e2e-8481-ndisp --set 'e2e-8481 ndisp notes'
qvm-run -p --no-gui e2e-8481-ndisp 'echo marker-ndisp-8481 > /home/user/marker-ndisp.txt; sync; cat /home/user/marker-ndisp.txt'
qvm-shutdown --wait e2e-8481-ndisp

qvm-create --class AppVM --template debian-13-xfce --label blue --prop netvm= e2e-8481-keep
qvm-notes e2e-8481-keep --set 'e2e-8481 keep notes'
qvm-run -p --no-gui e2e-8481-keep 'echo marker-keep-8481 > /home/user/marker-keep.txt; sync; cat /home/user/marker-keep.txt'
qvm-shutdown --wait e2e-8481-keep

qvm-create --class AppVM --template debian-13-xfce --label purple --prop netvm= e2e-8481-bkstore
qvm-start e2e-8481-bkstore
qvm-run -p --no-gui e2e-8481-bkstore 'mkdir -p /home/user/bk1 /home/user/bk2'

for vm in e2e-8481-app e2e-8481-ndisp e2e-8481-keep; do
  echo "-- $vm: $(qvm-prefs $vm klass) template=$(qvm-prefs $vm template) notes=$(qvm-notes $vm | tr '\n' '|')"
done

qvm-backup --yes --passphrase-file pass -d e2e-8481-bkstore /home/user/bk1 e2e-8481-app e2e-8481-ndisp
echo "backup1 rc=$?"
qvm-backup --yes --passphrase-file pass -d e2e-8481-bkstore /home/user/bk2 e2e-8481-keep e2e-8481-ndisp
echo "backup2 rc=$?"
qvm-run -p --no-gui e2e-8481-bkstore 'ls -la /home/user/bk1 /home/user/bk2'

qvm-remove -f e2e-8481-app e2e-8481-ndisp e2e-8481-keep
qvm-remove -f e2e-8481-tpl
qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | grep e2e-8481
echo "== setup done $(date -u +%FT%TZ)"
