#!/bin/bash
# usage: vtd_reg.sh <inst> <port> <xentag> <outdir>
set -uo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
VM="$LANE/vm"
inst=$1; PORT=$2; tag=$3; P=$4
mkdir -p "$P"
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 -p $PORT root@127.0.0.1"
LOG="$P/$inst-dom0.log"
echo "host_boot_id=$(cat /proc/sys/kernel/random/boot_id) host_ksm=$(cat /sys/kernel/mm/ksm/run) xen_build=$tag qemu: -device intel-iommu,intremap=on" > "$LOG"
"$LANE/scripts/vm_ctl.sh" start "$inst" "$PORT" "$tag" \
  "dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=all guest_loglvl=all iommu=force,verbose rmrr=0xf0=00:02.0 noreboot" "" \
  "-machine kernel-irqchip=split -device intel-iommu,intremap=on" >> "$LOG" 2>&1 || { echo BOOTFAIL >> "$LOG"; cp "$VM/runs/$inst/serial.log" "$P/$inst-serial.log"; "$LANE/scripts/vm_ctl.sh" stop "$inst"; exit 1; }
tar -C "$LANE/xtf" -cf - tests/selftest | $SSH "tar -C /root/e2e/xtf -xf -"
timeout 300 $SSH "bash -s" >> "$LOG" 2>&1 << "DOM0"
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
xl info | grep -E "xen_version|xen_commandline|virt_caps"
echo "--- xl dmesg: VT-d / RMRR / fault lines ---"
xl dmesg | grep -iE "VT-D|RMRR|iommu|fault|DMAR|remapping" | grep -viE "save:|restore" | head -60
echo "--- dom0 sees the network device and talks over it (this ssh session) ---"
lspci | head -20
echo "--- Normal-use: HVM guest (XTF selftest) under iommu=force ---"
sed "s|/srv/qubes-lab/runs/completion-20261212/XK-e2e/xtf|/root/e2e/xtf|g" /root/e2e/xtf/tests/selftest/test-hvm64-selftest.cfg > /tmp/st.cfg
xl create -c /tmp/st.cfg </dev/null
echo "--- xl dmesg fault lines after guest run ---"
xl dmesg | grep -iE "fault|DMAR:\[|iommu.*error" | head -20 || true
echo "fault_lines=$(xl dmesg | grep -ciE "DMA Read|DMA Write|fault addr|INTR-REMAP")"
DOM0
cp "$VM/runs/$inst/serial.log" "$P/$inst-serial.log"
"$LANE/scripts/vm_ctl.sh" stop "$inst"
echo DONE >> "$LOG"
