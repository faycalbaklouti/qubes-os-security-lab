#!/bin/bash
set -euo pipefail
LANE=<lane>
VM="$LANE/vm"
PORT=22902
P="$LANE/proof/xen-hypfs-path-buffer-1"
mkdir -p "$P"
HOST_INFO="host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id) host_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo 0)"
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p $PORT root@127.0.0.1"

gcc -Wall -Wextra -Werror -O2 -pthread "$LANE/scripts/tests/hypfs_race.c" -o "$LANE/scripts/tests/hypfs_race"

run_one() {
  local inst="$1"
  local xentag="$2"
  local outlog="$3"
  local expect_fail="$4"
  "$LANE/scripts/vm_ctl.sh" start "$inst" "$PORT" "$xentag"
  cat "$LANE/scripts/tests/hypfs_race" | $SSH "cat > /root/e2e/tests/hypfs_race && chmod +x /root/e2e/tests/hypfs_race"
  echo "$HOST_INFO" > "$outlog"
  if [ "$expect_fail" = "1" ]; then
    $SSH 'bash -s' << 'DOM0S' >> "$outlog" 2>&1 || true
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) dom0_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo 0)"
xl info | grep -E "xen_version|xen_commandline|cc_compiler" || true
/root/e2e/tests/hypfs_race 200000
DOM0S
  else
    $SSH 'bash -s' << 'DOM0P' >> "$outlog" 2>&1
set -euo pipefail
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) dom0_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo 0)"
xl info | grep -E "xen_version|xen_commandline|cc_compiler" || true
echo "--- Concurrent SMP XEN_HYPFS_OP_read race (200,000 iterations x 2 threads = 400,000 calls) ---"
/root/e2e/tests/hypfs_race 200000
echo "--- Normal-use regression: xenhypfs ls, tree, cat, write & XTF selftest ---"
xenhypfs ls /
xenhypfs tree
xenhypfs cat /buildinfo/compileinfo/compile_date
echo ""
xenhypfs cat /params/guest_loglvl
echo ""
xenhypfs write /params/guest_loglvl all
xenhypfs cat /params/guest_loglvl
echo ""
sed "s|<lane>/xtf|/root/e2e/xtf|g" /root/e2e/xtf/tests/selftest/test-hvm64-selftest.cfg > /tmp/st.cfg
xl create -c /tmp/st.cfg </dev/null
DOM0P
  fi
  cp "$VM/runs/$inst/serial.log" "$P/serial-${xentag}.log"
  "$LANE/scripts/vm_ctl.sh" stop "$inst"
}

run_one hypfs_stock stock-debugn "$P/stock-debugn-e2e.log" 1
run_one hypfs_patchn hypfs-debugn "$P/patched-debugn-e2e.log" 0
run_one hypfs_patchy hypfs-debugy "$P/patched-debugy-e2e.log" 0

echo "=== STOCK hypfs ==="
cat "$P/stock-debugn-e2e.log"
echo "=== PATCHED hypfs (debug=n) ==="
cat "$P/patched-debugn-e2e.log"
