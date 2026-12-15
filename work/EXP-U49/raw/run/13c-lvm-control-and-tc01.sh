#!/bin/bash
set -euo pipefail
echo "### 13c-lvm-control-and-tc01 $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab-u49-on-e2e1 KSM=on-at-L0"
echo "=== Verify qvm-backup archive created for u49-reg ==="
ls -lh /tmp/u49-reg-bak/
rm -rf /tmp/u49-reg-bak /tmp/u49-reg-pass
qvm-remove -f u49-reg

echo "=== Control: default vm-pool (lvm_thin) AppVM lifecycle ==="
if qvm-check u49-lvm-reg >/dev/null 2>&1; then qvm-kill u49-lvm-reg 2>/dev/null || true; qvm-remove -f u49-lvm-reg 2>/dev/null || true; fi
qvm-create --template fedora-44-xfce --label blue u49-lvm-reg
qvm-prefs u49-lvm-reg netvm ''
qvm-prefs u49-lvm-reg memory 512
qvm-prefs u49-lvm-reg maxmem 1024
qvm-start u49-lvm-reg
echo "LVM control: $(qvm-run -p -u root u49-lvm-reg 'echo LVM_CONTROL_OK' </dev/null)"
qvm-shutdown --wait --timeout 90 u49-lvm-reg
qvm-remove -f u49-lvm-reg

echo "=== Run TC_01_ZFSPool_solidstate unit suite against patched qubes.storage.zfs in dom0 ==="
python3 -m unittest -v qubes.tests.storage_zfs.TC_01_ZFSPool_solidstate 2>&1

echo "ALL_PATCH_AND_REGRESSION_TESTS_PASSED"
