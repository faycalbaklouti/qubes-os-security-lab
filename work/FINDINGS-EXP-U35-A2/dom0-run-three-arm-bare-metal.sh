#!/bin/bash
set -u
A="e2e-exp-u35-ver-a"
B="e2e-exp-u35-ver-b"
WDIR="/root/e2e/EXP-U35-ver"
cleanup() {
  for vm in "$A" "$B"; do
    qvm-kill "$vm" >/dev/null 2>&1 || true
    qvm-remove -f "$vm" >/dev/null 2>&1 || true
  done
  rm -rf "$WDIR"
}
trap cleanup EXIT

echo "WORKING: EXP-U35-ver - bare-metal two-domain live Xen grant-lifetime 3-arm verification"
date -u +%FT%TZ
hostname
cat /proc/sys/kernel/random/boot_id
echo "ksm_run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo absent)"
xl info | grep -E '^(xen_version|total_memory|free_memory)'
rpm -q qubes-core-dom0 xen-hypervisor
uname -r
echo -n "dom0 virtgpu/vhost/virgl packages: "
rpm -qa | grep -iE 'virtgpu|vhost|virgl|rutabaga' || echo "none"

for vm in "$A" "$B"; do
  qvm-kill "$vm" >/dev/null 2>&1 || true
  qvm-remove -f "$vm" >/dev/null 2>&1 || true
  qvm-create --class AppVM --template fedora-44-xfce --label red \
    --property virt_mode=pvh --property memory=600 --property maxmem=600 \
    --property vcpus=2 --property netvm="" "$vm"
  qvm-start "$vm"
  qvm-run -u root --pass-io "$vm" 'mkdir -p /tmp/exp-u35-ver && tar -C /tmp/exp-u35-ver -xzf -' < "$WDIR/live-bundle.tar.gz"
done

DA=$(xl domid "$A")
DB=$(xl domid "$B")
echo "granting qube (guest role): $A domid=$DA"
echo "mapping qube (device-server role): $B domid=$DB"
qvm-run -u root --pass-io "$B" 'uname -r; cat /proc/sys/kernel/random/boot_id' < /dev/null

for bin in xen-iovec-live-stock xen-iovec-live-fixed xen-iovec-live-reverted; do
  for mode in plain reuse unref; do
    echo "============================================================"
    rm -f "$WDIR/granter.out"
    qvm-run -u root --pass-io "$A" "/tmp/exp-u35-ver/granter $DB 12" < /dev/null > "$WDIR/granter.out" 2>&1 &
    GPID=$!
    GREF=""
    for i in $(seq 1 80); do
      GREF=$(grep -o 'GREF=[0-9]*' "$WDIR/granter.out" 2>/dev/null | cut -d= -f2)
      [ -n "$GREF" ] && break
      sleep 0.15
    done
    echo "RUN: $bin mode=$mode remote_domid=$DA gref=$GREF"
    qvm-run -u root --pass-io "$B" "cd /tmp/exp-u35-ver && LD_LIBRARY_PATH=/tmp/exp-u35-ver timeout 12 ./$bin $DA $mode $GREF; echo EXIT_CODE=\$?" < /dev/null
    wait "$GPID"
    echo "--- granting qube after the run:"
    cat "$WDIR/granter.out"
  done
done

echo "=== mapping qube dmesg tail ==="
qvm-run -u root --pass-io "$B" 'dmesg | tail -10' < /dev/null || true

cleanup
trap - EXIT
qvm-ls --raw-list | grep -E '^e2e-exp-u35-ver' || echo "CLEAN: no e2e-exp-u35-ver qubes remain"

