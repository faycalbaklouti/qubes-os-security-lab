#!/bin/bash
set -uo pipefail
BASE=/srv/qubes-lab/runs/exp-u55
VM="$BASE/vm"; LOGDIR="/dev/shm/exp-u55/logs"; mkdir -p "$LOGDIR"
tag="$1"; port="$2"; inst="step5-reg-${tag}"
cleanup() { "/dev/shm/exp-u55/vm_ctl.sh" stop "$inst" 2>/dev/null || true; }
trap cleanup EXIT
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 -p $port root@127.0.0.1"
{
echo "=== EXP-U55 STEP 5: Normal-Use Regression (build=$tag) ==="
echo "L0_host=$(hostname) L0_boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) build=$tag xen_sha256=$(sha256sum $BASE/builds/$tag/xen.gz | cut -c1-16) utc=$(date -u +%FT%TZ)"
"/dev/shm/exp-u55/vm_ctl.sh" start "$inst" "$port" "$tag" \
  "dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=all guest_loglvl=all iommu=force,verbose noreboot" \
  "xen-pciback.hide=(0000:00:04.0)" 4 || { echo "VERDICT: VM_START_FAILED"; exit 1; }
$SSH "bash -s" <<'REMOTE'
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
xl info | grep -E "xen_version|xen_extra|virt_caps|xen_commandline"
modprobe xen-pciback 2>/dev/null || true
xl pci-assignable-add 0000:00:04.0 2>&1 || true

cat > /tmp/sysnet.cfg <<'CFG'
name = "u55-sysnet"
type = "hvm"
vcpus = 2
memory = 512
bios_path_override = "/usr/share/seabios/bios-256k.bin"
kernel = "/boot/vmlinuz"
ramdisk = "/root/u55/guest-initrd.gz"
cmdline = "console=ttyS0 rdinit=/init u55_action=net_smoke"
pci = [ "0000:00:04.0" ]
serial = "pty"
on_reboot = "destroy"
on_crash = "destroy"
CFG

echo "--- 1. Three consecutive sys-net boot + e1000e MSI-X ping + clean shutdown cycles ---"
pass_net=0
for cyc in 1 2 3; do
  echo "=== Cycle $cyc ==="
  timeout 60 xl create -c /tmp/sysnet.cfg </dev/null > /tmp/net_${cyc}.con 2>&1 || true
  xl destroy u55-sysnet 2>/dev/null || true
  grep -E "e1000e.*Link is Up|packets transmitted|PCI-MSIX|GUEST_NET_SMOKE" /tmp/net_${cyc}.con
  if grep -q "3 packets received, 0% packet loss" /tmp/net_${cyc}.con && grep -q "PCI-MSIX-0000:00:04.0" /tmp/net_${cyc}.con; then
    pass_net=$((pass_net + 1))
  fi
done
echo "net_cycles_ok=$pass_net/3"

echo "--- 2. Six rapid assign/deassign cycles ---"
cat > /tmp/cyc.cfg <<'CFG'
name = "u55-cyc"
type = "hvm"
vcpus = 1
memory = 64
bios_path_override = "/usr/share/seabios/bios-256k.bin"
pci = [ "0000:00:04.0" ]
on_reboot = "destroy"
on_crash = "destroy"
CFG
ok_cyc=0
for i in 1 2 3 4 5 6; do
  if xl create -p /tmp/cyc.cfg >/dev/null 2>&1 && xl destroy u55-cyc >/dev/null 2>&1; then
    ok_cyc=$((ok_cyc + 1))
  fi
done
echo "assign_deassign_ok=$ok_cyc/6"
xl list
xl pci-assignable-list
echo "--- xl dmesg error check ---"
xl dmesg | grep -E "Assertion|BUG at|Xen BUG|FATAL|Panic|PAGE FAULT|DMAR.*fault|IOMMU.*fault" | head -n 20
echo STEP5_DONE
REMOTE
} 2>&1 | tee "$LOGDIR/${inst}.log"
cp "/dev/shm/exp-u55/runs/$inst/serial.log" "$LOGDIR/${inst}-serial.log"
