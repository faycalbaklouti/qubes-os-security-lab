#!/bin/bash
set -euo pipefail
LANE=<lane>
VM="$LANE/vm"
PORT=22915
P="$LANE/proof/02-vcpu-time-remote-update-1"
HOST_INFO="host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id) host_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo 0)"
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p $PORT root@127.0.0.1"

for xentag in stock-debugy stock-debugn; do
  inst="t3_${xentag//-/_}"
  "$LANE/scripts/vm_ctl.sh" start "$inst" "$PORT" "$xentag" \
    "dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot"
  tar -C "$LANE/xtf" -cf - tests/xke2e-vcpu-time-race | $SSH "tar -C /root/e2e/xtf -xf -"
  outlog="$P/stock3-${xentag}-dom0.log"
  echo "$HOST_INFO" > "$outlog"
  timeout 60 $SSH 'bash -s' << 'DOM0S' >> "$outlog" 2>&1 || true
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) dom0_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo 0)"
xl info | grep -E "xen_version|xen_commandline|cc_compiler" || true
sed "s|<lane>/xtf|/root/e2e/xtf|g" /root/e2e/xtf/tests/xke2e-vcpu-time-race/test-hvm64-xke2e-vcpu-time-race.cfg > /tmp/time64.cfg
sed "s|<lane>/xtf|/root/e2e/xtf|g" /root/e2e/xtf/tests/xke2e-vcpu-time-race/test-hvm32-xke2e-vcpu-time-race.cfg > /tmp/time32.cfg
echo "--- hvm64 native do_vcpu_op (5,000 iterations) ---"
xl create -c /tmp/time64.cfg </dev/null || true
echo "--- hvm32 compat_vcpu_op (5,000 iterations) ---"
xl create -c /tmp/time32.cfg </dev/null || true
DOM0S
  cp "$VM/runs/$inst/serial.log" "$P/serial3-${xentag}.log"
  "$LANE/scripts/vm_ctl.sh" stop "$inst"
  echo "=== $xentag ==="
  cat "$outlog"
done
