#!/bin/bash
# Make the backup: a disposable template with the sriov-pool feature and with one VF assigned to it.
. /root/sriov-test/lib.sh
exec > >(tee "$LOGS/02-backup.log") 2>&1
ids

echo "=== the template of the restore disposable"
MGMT=$(qubes-prefs management_dispvm)
echo "management_dispvm=$MGMT template=$(qvm-prefs "$MGMT" template) netvm=$(qvm-prefs "$MGMT" netvm)"
echo

echo "=== a qube that keeps the backup file, and the disposable template that goes into the backup"
for q in "$TPL" "$STORE"; do
  qvm-check -q --running "$q" 2>/dev/null && run qvm-kill "$q"
  qvm-check -q "$q" 2>/dev/null && run qvm-remove -f "$q"
done
run qvm-create --class AppVM --template fedora-44-xfce --label red --prop netvm= "$STORE"
run qvm-create --class AppVM --template fedora-44-xfce --label red --prop netvm= "$TPL"
run qvm-prefs "$TPL" template_for_dispvms True
run qvm-prefs "$TPL" memory 700
run qvm-prefs "$TPL" vcpus 1
run qvm-prefs "$TPL" qrexec_timeout 600
run qvm-features "$TPL" sriov-pool "$VF_ID"
run qvm-pci assign --required "$TPL" "$PORT_VF2"
run qvm-features "$TPL"
show_assignments "$TPL"

echo "=== back it up, then remove the original"
printf 'sriov-pool-restore-test\n' > "$PASS"
run timeout 600 qvm-run --no-gui -p "$STORE" 'mkdir -p /home/user/backup && echo started'
echo "### $(date -u +%FT%TZ) \$ qvm-backup --yes --no-compress --passphrase-file $PASS -d $STORE /home/user/backup $TPL | sed '/^VMs not selected/,\$d'"
qvm-backup --yes --no-compress --passphrase-file "$PASS" -d "$STORE" /home/user/backup "$TPL" 2>&1 | sed '/^VMs not selected/,$d'
echo "### exit=${PIPESTATUS[0]}"
echo
run qvm-run --no-gui -p "$STORE" 'ls -la /home/user/backup'
qvm-run --no-gui -p "$STORE" 'ls -1 /home/user/backup | head -1' > "$D/backup-name"
echo "backup file: /home/user/backup/$(cat "$D/backup-name")"
run qvm-remove -f "$TPL"
vf_lines
echo "=== 02-backup done $(date -u +%FT%TZ)"
