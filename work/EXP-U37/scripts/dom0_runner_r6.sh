#!/bin/bash
set -uo pipefail
exec </dev/null
exec > >(tee -a /root/exp-u37/audit-and-verify-r6.log) 2>&1
echo "=== START LIVE AUDIT & VERIFY R6 $(date -u +%Y-%m-%dT%H:%M:%SZ) ==="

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

qvm-features dom0 preload-dispvm-max 0 </dev/null || true
cleanup_sdw_vms
kill_all_disps

# Cap maxmem=1200 (1800 on sd-app) and memory=800 so qmemman never balloons sd-log/sys-firewall to 6.5 GiB and Xen always keeps >10 GiB free RAM (>1500 MiB preload threshold!)
qvm-prefs sys-firewall maxmem 1200 </dev/null || true
for vm in $(qvm-ls --raw-list | grep '^sd-'); do
  qvm-prefs "$vm" memory 800 </dev/null 2>/dev/null || true
  qvm-prefs "$vm" maxmem 1200 </dev/null 2>/dev/null || true
  qvm-prefs "$vm" qrexec_timeout 1800 </dev/null 2>/dev/null || true
done
qvm-prefs sd-app maxmem 1800 </dev/null 2>/dev/null || true

# Restart sys-firewall & sd-log under their new maxmem=1200 caps so Xen immediately frees >11 GiB RAM
qvm-kill sys-firewall 2>/dev/null || true
qvm-kill sd-log 2>/dev/null || true
sleep 2
qvm-start sys-firewall </dev/null || true
qvm-start sd-log </dev/null

echo "=== XEN FREE MEMORY BEFORE PRELOAD ==="
xl list
xl info | grep -E "total_memory|free_memory"

# Enable preloading (free_memory > 11000 MiB >> 1500 MiB threshold -> qubesd preloads sd-viewer immediately!)
qvm-features dom0 preload-dispvm-max "" </dev/null || true
qvm-features dom0 preload-dispvm-max 1 </dev/null || true

for st in nonsdw atk_viewer f01; do
  echo ">>> [$(date -u +%Y-%m-%dT%H:%M:%SZ)] STAGE: $st <<<"
  if [ "$st" = "f01" ]; then
    python3 /root/exp-u37/u37_verify_patches.py f01 </dev/null || echo "VERIFY_FAILED: f01 rc=$?"
  else
    python3 /root/exp-u37/u37_live_audit.py "$st" </dev/null || echo "STAGE_FAILED: $st rc=$?"
  fi
  cleanup_sdw_vms
done

qvm-features dom0 preload-dispvm-max 0 </dev/null || true
cleanup_sdw_vms
kill_all_disps

for st in atk_proxy atk_devices atk_gpg usb_updater e2e; do
  echo ">>> [$(date -u +%Y-%m-%dT%H:%M:%SZ)] LIVE AUDIT STAGE: $st <<<"
  python3 /root/exp-u37/u37_live_audit.py "$st" </dev/null || echo "STAGE_FAILED: $st rc=$?"
  cleanup_sdw_vms
done

for vf in f02 f03 f04 f05 f06; do
  echo ">>> [$(date -u +%Y-%m-%dT%H:%M:%SZ)] 3-ARM VERIFY: $vf <<<"
  python3 /root/exp-u37/u37_verify_patches.py "$vf" </dev/null || echo "VERIFY_FAILED: $vf rc=$?"
  cleanup_sdw_vms
done

qvm-features dom0 preload-dispvm-max 1 </dev/null || true
echo "=== FINAL LOG LISTING ==="
ls -la /root/exp-u37/logs/
echo "=== LIVE AUDIT & VERIFY R6 DONE $(date -u +%Y-%m-%dT%H:%M:%SZ) ==="
