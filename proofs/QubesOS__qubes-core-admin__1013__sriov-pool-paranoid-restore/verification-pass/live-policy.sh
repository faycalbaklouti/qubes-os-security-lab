#!/bin/bash
set -u
L=/root/sriov-verify; mkdir -p $L
exec > >(tee $L/policy-live.log) 2>&1
echo "# host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) env=nested Qubes OS 4.3.2 lab (KSM on at L0)"
rpm -q qubes-core-dom0 qubes-core-qrexec-dom0 xen-hypervisor
sha256sum /etc/qubes/policy.d/85-admin-backup-restore.policy
grep -n -E 'feature.Set|property.Set|device' /etc/qubes/policy.d/85-admin-backup-restore.policy
M=test-mgmt; T=test-restored
qvm-shutdown --wait --timeout 120 $M >/dev/null 2>&1; qvm-remove -f $M $T >/dev/null 2>&1
START=$(date '+%Y-%m-%d %H:%M:%S')
qvm-create --class AppVM --template debian-13-xfce --label red --prop netvm='' $M
qvm-create --class AppVM --template debian-13-xfce --label red --prop netvm='' $T
qvm-tags $M add backup-restore-mgmt
qvm-tags $T add backup-restore-in-progress
echo "tags: $M=[$(qvm-tags $M | tr '\n' ' ')] $T=[$(qvm-tags $T | tr '\n' ' ')]"
qvm-start $M || { echo START_FAIL; }
call() {
  echo "--- in $M: printf '$2' | qrexec-client-vm $T $1"
  qvm-run --pass-io --no-gui $M "printf '$2' | qrexec-client-vm $T $1 > /tmp/sriov-verify.out 2>/tmp/sriov-verify.err; echo rc=\$?; od -An -c /tmp/sriov-verify.out | head -2; cat /tmp/sriov-verify.err" < /dev/null
}
call admin.vm.feature.Set+sriov-pool 8086:10ca
call admin.vm.property.Set+template_for_dispvms True
call admin.vm.device.pci.Assign+dom0+00_02.0 ''
call admin.vm.device.pci.Attach+dom0+00_02.0 ''
echo "=== dom0 view of $T after the calls"
qvm-features $T
echo "template_for_dispvms=$(qvm-prefs $T template_for_dispvms)"
echo "=== control: same feature.Set after removing the backup-restore-mgmt tag from $M"
qvm-tags $M del backup-restore-mgmt
call admin.vm.feature.Set+sriov-pool 0000:0000
echo "=== qrexec policy daemon decisions for these calls"
journalctl --since "$START" --no-pager -o cat 2>/dev/null | grep -E "test-" | grep -E "allowed|denied|refused" | head -20
echo "=== cleanup"
qvm-shutdown --wait --timeout 120 $M
qvm-remove -f $M $T
qvm-ls --raw-list | grep -c test- || true
echo LIVE_POLICY_DONE
