#!/bin/bash
set -u
S=$(od -An -N2 -tx1 /dev/urandom | tr -d ' \n')
M=e2e-restore-mgmt-$S
T=e2e-restored-$S
echo "# boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) $(cat /etc/qubes-release)"
rpm -q qubes-core-dom0 qubes-core-qrexec-dom0
sha256sum /etc/qubes/policy.d/85-admin-backup-restore.policy
grep -n -E 'feature\.Set|property\.Set|device' /etc/qubes/policy.d/85-admin-backup-restore.policy
START=$(date '+%Y-%m-%d %H:%M:%S')
qvm-create --class AppVM --template debian-13-xfce --label red --prop netvm='' "$M"
qvm-create --class AppVM --template debian-13-xfce --label red --prop netvm='' "$T"
qvm-tags "$M" add backup-restore-mgmt
qvm-tags "$T" add backup-restore-in-progress
echo "tags: $M=[$(qvm-tags "$M" | tr '\n' ' ')] $T=[$(qvm-tags "$T" | tr '\n' ' ')]"
qvm-start "$M"

call() {
  echo "--- in $M: printf '$2' | qrexec-client-vm $T $1"
  qvm-run --pass-io --no-gui "$M" "printf '$2' | qrexec-client-vm $T $1 > /tmp/out 2> /tmp/err; echo rc=\$?; od -An -c /tmp/out | head -1; cat /tmp/err" < /dev/null
}

call admin.vm.feature.Set+sriov-pool 8086:10ca
call admin.vm.property.Set+template_for_dispvms True
call admin.vm.device.pci.Assign+dom0+00_02.0 ''
call admin.vm.device.pci.Attach+dom0+00_02.0 ''
echo "=== dom0 view of $T after the calls"
echo "sriov-pool=$(qvm-features "$T" sriov-pool) template_for_dispvms=$(qvm-prefs "$T" template_for_dispvms)"
echo "=== control: the same feature call after removing backup-restore-mgmt from $M"
qvm-tags "$M" del backup-restore-mgmt
call admin.vm.feature.Set+sriov-pool 0000:0000
echo "=== qrexec policy decisions for these calls (journal)"
journalctl --since "$START" --no-pager -o cat | grep -F -e "$M -> $T" | grep -E 'allowed|denied'
echo "=== cleanup"
qvm-shutdown --wait --timeout 120 "$M"
qvm-remove -f "$M" "$T"
echo "qubes left with suffix $S: $(qvm-ls --raw-list | grep -c -e "$S")"
echo LIVE_POLICY_DONE
