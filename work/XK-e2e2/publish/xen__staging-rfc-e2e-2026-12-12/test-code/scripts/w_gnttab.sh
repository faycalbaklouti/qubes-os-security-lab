#!/bin/bash
set -euo pipefail
LANE=<lane>
VM="$LANE/vm"
HOST_INFO="host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id) host_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo 0)"

PORT=22906
P="$LANE/proof/03-gnttab-eperm-1"
mkdir -p "$P"
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p $PORT root@127.0.0.1"

"$LANE/scripts/vm_ctl.sh" start gnt_patchy "$PORT" gnttab-debugy \
  "dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot"
outlog="$P/patched-debugy-dom0.log"
echo "$HOST_INFO" > "$outlog"
$SSH 'bash -s' << 'DOM0' >> "$outlog" 2>&1
set -euo pipefail
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) dom0_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo 0)"
xl info | grep -E "xen_version|xen_commandline|cc_compiler" || true
sed "s|<lane>/xtf|/root/e2e/xtf|g" /root/e2e/xtf/tests/xke2e-gnttab-eperm/test-hvm64-xke2e-gnttab-eperm.cfg > /tmp/gnt.cfg
echo "--- Running GNTTABOP_copy(0xfee00) + RAM-to-RAM copy on patched CONFIG_DEBUG=y Xen ---"
xl create -c /tmp/gnt.cfg </dev/null
echo "--- Normal-use regression: XTF hvm64 selftest ---"
sed "s|<lane>/xtf|/root/e2e/xtf|g" /root/e2e/xtf/tests/selftest/test-hvm64-selftest.cfg > /tmp/st.cfg
xl create -c /tmp/st.cfg </dev/null
DOM0
cp "$VM/runs/gnt_patchy/serial.log" "$P/patched-debugy-serial.log"
"$LANE/scripts/vm_ctl.sh" stop gnt_patchy
echo "[w_gnttab] DONE"
