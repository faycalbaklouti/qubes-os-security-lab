#!/bin/bash
set -euo pipefail
LANE=<lane>
VM="$LANE/vm"
HOST_INFO="host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id) host_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo 0)"

PORT=22914
P="$LANE/proof/01-vpic-poll-lock-1"
mkdir -p "$P"
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p $PORT root@127.0.0.1"

# Stock CONFIG_DEBUG=n release-build BUG_ON(irq < 0) crash!
"$LANE/scripts/vm_ctl.sh" start vpic2_stock "$PORT" stock-debugn \
  "dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot"
tar -C "$LANE/xtf" -cf - tests/xke2e-vpic-race | $SSH "tar -C /root/e2e/xtf -xf -"
echo "$HOST_INFO" > "$P/stock-dom0.log"
timeout 35 $SSH 'echo dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) dom0_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo 0) && xl info | grep -E "xen_version|xen_commandline|cc_compiler" && sed "s|<lane>/xtf|/root/e2e/xtf|g" /root/e2e/xtf/tests/xke2e-vpic-race/test-hvm32-xke2e-vpic-race.cfg > /tmp/vpic.cfg && xl create -c /tmp/vpic.cfg </dev/null' >> "$P/stock-dom0.log" 2>&1 || true
echo 'serial = "pty"' >> /tmp/vpic.cfg
sleep 3
cp "$VM/runs/vpic2_stock/serial.log" "$P/stock-serial.log"
"$LANE/scripts/vm_ctl.sh" stop vpic2_stock

# Patched CONFIG_DEBUG=n release-build 5,000,000-iteration survival + HVM/XTF regression!
"$LANE/scripts/vm_ctl.sh" start vpic2_patch "$PORT" vpic-debugn \
  "dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot"
tar -C "$LANE/xtf" -cf - tests/xke2e-vpic-race | $SSH "tar -C /root/e2e/xtf -xf -"
echo "$HOST_INFO" > "$P/patched-dom0.log"
$SSH 'bash -s' << 'DOM0' >> "$P/patched-dom0.log" 2>&1
set -euo pipefail
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) dom0_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo 0)"
xl info | grep -E "xen_version|xen_commandline|cc_compiler" || true
sed "s|<lane>/xtf|/root/e2e/xtf|g" /root/e2e/xtf/tests/xke2e-vpic-race/test-hvm32-xke2e-vpic-race.cfg > /tmp/vpic.cfg
echo 'serial = "pty"' >> /tmp/vpic.cfg
echo "--- Running 5,000,000-iteration 2-vCPU vPIC poll vs OCW3 SMM race on patched release Xen ---"
xl create -c /tmp/vpic.cfg </dev/null
echo "--- Normal-use regression: XTF hvm64 selftest + HVM save/restore ---"
sed "s|<lane>/xtf|/root/e2e/xtf|g" /root/e2e/xtf/tests/selftest/test-hvm64-selftest.cfg > /tmp/st.cfg
xl create -c /tmp/st.cfg </dev/null
cat << 'CFG' > /tmp/hvm-reg.cfg
name = "hvm-vpic-reg"
type = "hvm"
vcpus = 2
memory = 256
vga = "none"
nographic = 1
CFG
xl create /tmp/hvm-reg.cfg
D=$(xl domid hvm-vpic-reg)
xl save "$D" /tmp/vpic-reg.chk
xl restore /tmp/vpic-reg.chk
D2=$(xl domid hvm-vpic-reg)
xl qemu-monitor-command "$D2" "info status"
xl destroy "$D2"
rm -f /tmp/vpic-reg.chk
DOM0
cp "$VM/runs/vpic2_patch/serial.log" "$P/patched-serial.log"
"$LANE/scripts/vm_ctl.sh" stop vpic2_patch
echo "=== STOCK VPIC SERIAL TAIL ==="
tail -n 45 "$P/stock-serial.log"
echo "=== PATCHED VPIC DOM0 LOG ==="
cat "$P/patched-dom0.log"
