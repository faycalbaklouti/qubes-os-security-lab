#!/bin/bash
set -euo pipefail
LANE=<lane>
VM="$LANE/vm"
HOST_INFO="host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id) host_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo 0)"

PORT=22905
P="$LANE/proof/02-vcpu-time-remote-update-1"
mkdir -p "$P"
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p $PORT root@127.0.0.1"

run_time_variant() {
  local inst="$1"
  local xentag="$2"
  local outlog="$3"
  local expect_fail="$4"
  "$LANE/scripts/vm_ctl.sh" start "$inst" "$PORT" "$xentag" \
    "dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot"
  tar -C "$LANE/xtf" -cf - tests/xke2e-vcpu-time-race | $SSH "tar -C /root/e2e/xtf -xf -"
  echo "$HOST_INFO" > "$outlog"
  if [ "$expect_fail" = "1" ]; then
    timeout 60 $SSH 'bash -s' << 'DOM0S' >> "$outlog" 2>&1 || true
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) dom0_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo 0)"
xl info | grep -E "xen_version|xen_commandline|cc_compiler" || true
sed "s|<lane>/xtf|/root/e2e/xtf|g" /root/e2e/xtf/tests/xke2e-vcpu-time-race/test-hvm64-xke2e-vcpu-time-race.cfg > /tmp/time64.cfg
sed "s|<lane>/xtf|/root/e2e/xtf|g" /root/e2e/xtf/tests/xke2e-vcpu-time-race/test-hvm32-xke2e-vcpu-time-race.cfg > /tmp/time32.cfg
echo "--- hvm64 native do_vcpu_op ---"
xl create -c /tmp/time64.cfg </dev/null || true
echo "--- hvm32 compat_vcpu_op ---"
xl create -c /tmp/time32.cfg </dev/null || true
DOM0S
  else
    $SSH 'bash -s' << 'DOM0P' >> "$outlog" 2>&1
set -euo pipefail
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) dom0_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo 0)"
xl info | grep -E "xen_version|xen_commandline|cc_compiler" || true
sed "s|<lane>/xtf|/root/e2e/xtf|g" /root/e2e/xtf/tests/xke2e-vcpu-time-race/test-hvm64-xke2e-vcpu-time-race.cfg > /tmp/time64.cfg
sed "s|<lane>/xtf|/root/e2e/xtf|g" /root/e2e/xtf/tests/xke2e-vcpu-time-race/test-hvm32-xke2e-vcpu-time-race.cfg > /tmp/time32.cfg
echo "--- hvm64 native do_vcpu_op (40,000 map/unmap iterations) ---"
xl create -c /tmp/time64.cfg </dev/null
echo "--- hvm32 compat_vcpu_op (40,000 map/unmap iterations) ---"
xl create -c /tmp/time32.cfg </dev/null
echo "--- Normal-use regression: XTF selftest + dom0 monotonic clock ---"
sed "s|<lane>/xtf|/root/e2e/xtf|g" /root/e2e/xtf/tests/selftest/test-hvm64-selftest.cfg > /tmp/st.cfg
xl create -c /tmp/st.cfg </dev/null
date +%s.%N && sleep 0.5 && date +%s.%N
DOM0P
  fi
  sleep 2
  cp "$VM/runs/$inst/serial.log" "$P/serial2-${xentag}.log"
  "$LANE/scripts/vm_ctl.sh" stop "$inst"
}

run_time_variant t2_stocky stock-debugy "$P/stock2-debugy-dom0.log" 1
run_time_variant t2_stockn stock-debugn "$P/stock2-debugn-dom0.log" 1
run_time_variant t2_patchy vcpu-time-debugy "$P/patched2-debugy-dom0.log" 0
run_time_variant t2_patchn vcpu-time-debugn "$P/patched2-debugn-dom0.log" 0

echo "=== STOCK TIME (debug=y) ==="
cat "$P/stock2-debugy-dom0.log"
tail -n 30 "$P/serial2-stock-debugy.log"
echo "=== STOCK TIME (debug=n) ==="
cat "$P/stock2-debugn-dom0.log"
echo "=== PATCHED TIME (debug=y) ==="
cat "$P/patched2-debugy-dom0.log"
