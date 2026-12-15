#!/bin/bash
set -uo pipefail
exec </dev/null
exec > >(tee -a /root/exp-u37/audit-and-verify-r7.log) 2>&1
echo "=== START WRAP-UP R7 $(date -u +%Y-%m-%dT%H:%M:%SZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) ==="

cleanup_sdw_vms() {
  for vm in $(qvm-ls --raw-data | awk -F'|' '$2 ~ /Running|Transient|Paused|Suspended/ {print $1}' | grep -E '^(sd-|e2e-u37-)' | grep -v '^sd-log$' || true); do
    qvm-kill "$vm" 2>/dev/null || true
  done
  for vm in e2e-u37-nonsdw e2e-u37-viewer-atk e2e-u37-proxy-atk e2e-u37-devices-atk e2e-u37-f01-atk; do
    qvm-kill "$vm" 2>/dev/null || true
    qvm-remove -f "$vm" 2>/dev/null || true
  done
}
kill_all_disps() {
  for vm in $(qvm-ls --raw-data | awk -F'|' '$2 ~ /Running|Transient|Paused|Suspended/ {print $1}' | grep '^disp' || true); do
    qvm-kill "$vm" 2>/dev/null || true
  done
}

qvm-features dom0 preload-dispvm-max 0 || true
cleanup_sdw_vms
kill_all_disps
# Idle network and USB qubes burn ~100% vCPU each in this nested L2 lab and starve qube boots; none of the remaining stages needs them until e2e
qvm-shutdown --wait --timeout 300 sys-whonix sys-usb 2>/dev/null || qvm-kill sys-whonix sys-usb 2>/dev/null || true
qvm-shutdown --wait --timeout 300 sys-firewall 2>/dev/null || qvm-kill sys-firewall 2>/dev/null || true
qvm-shutdown --wait --timeout 300 sys-net 2>/dev/null || qvm-kill sys-net 2>/dev/null || true
xl list; xl info | grep -E "total_memory|free_memory"

qvm-features dom0 preload-dispvm-max "" || true
qvm-features dom0 preload-dispvm-max 1 || true
for st in f01 atk_viewer; do
  echo ">>> [$(date -u +%Y-%m-%dT%H:%M:%SZ)] R7 STAGE: $st <<<"
  if [ "$st" = "f01" ]; then
    timeout 3000 python3 /root/exp-u37/u37_verify_patches.py f01 || echo "VERIFY_FAILED: f01 rc=$?"
  else
    timeout 3000 python3 /root/exp-u37/u37_live_audit.py "$st" || echo "STAGE_FAILED: $st rc=$?"
  fi
  cleanup_sdw_vms
done

qvm-features dom0 preload-dispvm-max 0 || true
cleanup_sdw_vms
kill_all_disps
for st in f03 atk_gpg e2e; do
  echo ">>> [$(date -u +%Y-%m-%dT%H:%M:%SZ)] R7 STAGE: $st <<<"
  if [ "$st" = "f03" ]; then
    timeout 3000 python3 /root/exp-u37/u37_verify_patches.py f03 || echo "VERIFY_FAILED: f03 rc=$?"
  else
    timeout 3000 python3 /root/exp-u37/u37_live_audit.py "$st" || echo "STAGE_FAILED: $st rc=$?"
  fi
  cleanup_sdw_vms
done

qvm-features dom0 preload-dispvm-max 1 || true
echo "=== RPM -V AFTER R7 ==="
rpm -V securedrop-workstation-dom0-config; echo "RPMV_RC=$?"
ls -la /root/exp-u37/logs/
echo "=== WRAP-UP R7 DONE $(date -u +%Y-%m-%dT%H:%M:%SZ) ==="
