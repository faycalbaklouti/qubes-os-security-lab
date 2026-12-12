#!/bin/bash
set -euo pipefail
LANE=<lane>
VM="$LANE/vm"
HOST_INFO="host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id) host_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo 0)"

PORT=22901
P="$LANE/proof/xen-hvm-mtrr-save-1"
mkdir -p "$P"
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p $PORT root@127.0.0.1"

run_mtrr_case() {
  local inst="$1"
  local xentag="$2"
  local outlog="$3"
  "$LANE/scripts/vm_ctl.sh" start "$inst" "$PORT" "$xentag" \
    "dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot"
  tar -C "$LANE/xtf" -cf - tests/xke2e-mtrr-save | $SSH "tar -C /root/e2e/xtf -xf -"
  echo "$HOST_INFO" > "$outlog"
  $SSH 'bash -s' << 'DOM0' >> "$outlog" 2>&1
set -euo pipefail
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) dom0_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo 0)"
xl info | grep -E "xen_version|xen_commandline|cc_compiler" || true
xl dmesg -c >/dev/null
sed "s|<lane>/xtf|/root/e2e/xtf|g" /root/e2e/xtf/tests/xke2e-mtrr-save/test-hvm64-xke2e-mtrr-save.cfg > /tmp/mtrr.cfg
echo 'vga = "none"' >> /tmp/mtrr.cfg
echo 'nographic = 1' >> /tmp/mtrr.cfg
xl create /tmp/mtrr.cfg
D=$(xl domid test-hvm64-xke2e-mtrr-save)
sleep 1
echo "--- Dom0 xen-hvmctx PRE-SAVE ---"
xen-hvmctx "$D" | grep -A 10 "MTRR:"
xl save "$D" /tmp/mtrr.chk
xl restore /tmp/mtrr.chk
D2=$(xl domid test-hvm64-xke2e-mtrr-save)
echo "--- Dom0 xen-hvmctx POST-RESTORE ---"
xen-hvmctx "$D2" | grep -A 10 "MTRR:"
for i in $(seq 1 25); do
  xl list | grep -q "test-hvm64-xke2e-mtrr-save" || break
  sleep 0.5
done
echo "--- Guest console / xl dmesg (PRE-SAVE & POST-RESTORE guest rdmsr) ---"
xl dmesg | grep -E "d${D}|d${D2}|MTRR|var\[|Test result|Fail:|Success:" || xl dmesg
echo "--- Normal-use regression: XTF hvm64 selftest ---"
sed "s|<lane>/xtf|/root/e2e/xtf|g" /root/e2e/xtf/tests/selftest/test-hvm64-selftest.cfg > /tmp/st.cfg
xl create -c /tmp/st.cfg </dev/null
rm -f /tmp/mtrr.chk
DOM0
  cp "$VM/runs/$inst/serial.log" "$P/serial-${xentag}.log"
  "$LANE/scripts/vm_ctl.sh" stop "$inst"
}

run_mtrr_case mtrr_stock stock-debugy "$P/stock-debugy-e2e.log"
run_mtrr_case mtrr_patchy mtrr-debugy "$P/patched-debugy-e2e.log"
run_mtrr_case mtrr_patchn mtrr-debugn "$P/patched-debugn-e2e.log"
echo "[w_mtrr] DONE"
