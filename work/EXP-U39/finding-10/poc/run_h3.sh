#!/bin/bash
set -uo pipefail
BASE=/srv/qubes-lab/runs/exp-u39
VM="$BASE/vm"
LOGDIR="$BASE/logs"
mkdir -p "$LOGDIR"
SSH_BASE="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 -o ServerAliveInterval=5 -o ServerAliveCountMax=3"
tag="$1"; port="$2"
inst="h3b-${tag}"
echo "aws3 host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
"$BASE/vm_ctl.sh" start "$inst" "$port" "$tag" \
  "dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=all guest_loglvl=all iommu=force,verbose noreboot" \
  "xen-pciback.hide=(0000:00:04.0)(0000:00:05.0)(0000:00:06.0)"
SSH="$SSH_BASE -p $port root@127.0.0.1"
tar -C "$BASE/xtf" -cf - tests | $SSH "mkdir -p /root/u39/xtf && tar -C /root/u39/xtf -xf -"
$SSH -n '
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
xl info | grep -E "xen_version|xen_extra|virt_caps"
modprobe xen-pciback || true
xl pci-assignable-add 0000:00:04.0 2>&1 || true
mk() { # name file vcpus
cat > /tmp/$1.cfg <<CFG
name = "$1"
type = "hvm"
vcpus = $3
memory = 128
firmware_override = "$2"
pci = [ "0000:00:04.0" ]
on_reboot = "destroy"
on_crash = "destroy"
CFG
}
rst() { # QEMU e1000e has no FLR: clear MSI-X control left by the last owner, as a device reset would
xl pci-assignable-remove 0000:00:04.0 >/dev/null 2>&1
setpci -s 00:04.0 a2.w=0000
c=$(setpci -s 00:04.0 a2.w)
xl pci-assignable-add 0000:00:04.0 >/dev/null 2>&1
echo "rst msix_ctrl=$c"
}
echo "--- A. u39-msix-race (4 vCPU: 3 APs hammer in-Xen msixtbl_read while BSP toggles MSI-X enable) ---"
mk u39-race /root/u39/xtf/tests/u39-msix-race/test-hvm64-u39-msix-race 4
rst; timeout 240 xl create -c /tmp/u39-race.cfg </dev/null 2>&1 | tail -n 14 || echo "race_rc=$?"
xl destroy u39-race 2>/dev/null || true
echo "--- B. xke2e-msix-race (2 vCPU) ---"
mk u39-c1 /root/u39/xtf/tests/xke2e-msix-race/test-hvm64-xke2e-msix-race 2
rst; timeout 120 xl create -c /tmp/u39-c1.cfg </dev/null 2>&1 | tail -n 6 || echo "c1_rc=$?"
xl destroy u39-c1 2>/dev/null || true
echo "--- C. destroy mid-hammer x10 (u39-msix-race killed while APs run) ---"
for i in 1 2 3 4 5 6 7 8 9 10; do
  rst >/dev/null; xl create /tmp/u39-race.cfg >/dev/null 2>&1 || echo "create_fail_$i"
  sleep 3
  xl destroy u39-race 2>&1 || echo "destroy_fail_$i"
done
xl list
echo "--- D. Linux HVM attach/detach hotplug loop x15 ---"
cat > /tmp/hvm-linux.cfg <<CFG
name = "u39-hvm-linux"
type = "hvm"
vcpus = 2
memory = 512
bios_path_override = "/usr/share/seabios/bios-256k.bin"
kernel = "/boot/vmlinuz"
ramdisk = "/root/u39/guest-initrd.gz"
cmdline = "console=ttyS0 rdinit=/init u39_action=sleep"
on_reboot = "destroy"
on_crash = "destroy"
CFG
xl create /tmp/hvm-linux.cfg >/dev/null 2>&1 || echo "linux_create_fail"
sleep 15
for i in $(seq 1 15); do
  rst >/dev/null; xl pci-attach u39-hvm-linux 0000:00:04.0 2>&1 | tail -n1
  sleep 1
  xl pci-detach u39-hvm-linux 0000:00:04.0 2>&1 | tail -n1
  sleep 1
done
xl pci-assignable-list
xl destroy u39-hvm-linux 2>/dev/null || true
xl pci-assignable-list
echo "--- F. destroy under interrupt load (Linux HVM + e1000e, ping flood) x4 ---"
cat > /tmp/hvm-flood.cfg <<CFG
name = "u39-flood"
type = "hvm"
vcpus = 2
memory = 512
bios_path_override = "/usr/share/seabios/bios-256k.bin"
kernel = "/boot/vmlinuz"
ramdisk = "/root/u39/guest-initrd.gz"
cmdline = "console=ttyS0 rdinit=/init u39_action=irq_flood"
pci = [ "0000:00:04.0" ]
on_reboot = "destroy"
on_crash = "destroy"
CFG
for i in 1 2 3 4; do
  rst >/dev/null; xl create /tmp/hvm-flood.cfg >/dev/null 2>&1 || echo "flood_create_fail_$i"
  sleep 25
  xl destroy u39-flood 2>&1 || echo "flood_destroy_fail_$i"
  sleep 2
done
xl list
xl pci-assignable-list
echo "--- E. xl dmesg problems ---"
xl dmesg | grep -E "Assertion|BUG|Xen BUG|FATAL|Panic|page fault|Hardware Dom0 crashed|IOMMU.*fault|DMAR.*fault" | head -n 20
echo "STAGE_DONE"
' 2>&1 | tee "$LOGDIR/h3b-${tag}.log" || echo "[$tag] SSH disconnected (rc=$?)"
cp "$BASE/runs/$inst/serial.log" "$LOGDIR/h3b-${tag}-serial.log"
grep -n -E "Assertion|BUG at|Xen BUG|FATAL|Panic|Fatal|Hardware Dom0 crashed|Xen call trace" "$LOGDIR/h3b-${tag}-serial.log" | head -n 20
"$BASE/vm_ctl.sh" stop "$inst"
