#!/bin/bash
set -uo pipefail
BASE=/srv/qubes-lab/runs/exp-u39
VM="$BASE/vm"; LOGDIR="$BASE/logs"; mkdir -p "$LOGDIR"
tag="$1"; port="$2"; inst="reg-${tag}"
cleanup() { "$BASE/vm_ctl.sh" stop "$inst" 2>/dev/null || true; }
trap cleanup EXIT
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 -o ServerAliveInterval=5 -o ServerAliveCountMax=3 -p $port root@127.0.0.1"
{
echo "aws3 host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) build=$tag xen.gz sha256=$(sha256sum $BASE/builds/$tag/xen.gz | cut -c1-16) test=normal_e1000e_msix_regression"
"$BASE/vm_ctl.sh" start "$inst" "$port" "$tag" \
  "dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=all guest_loglvl=all iommu=force,verbose noreboot" \
  "xen-pciback.hide=(0000:00:04.0)(0000:00:05.0)(0000:00:06.0)"
$SSH "bash -s" <<'REMOTE'
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
xl info | grep -E "xen_version|xen_extra|virt_caps"
modprobe xen-pciback 2>/dev/null || true
xl pci-assignable-add 0000:00:04.0
cat > /tmp/hvm-linux.cfg <<'CFG'
name = "u39-hvm-linux"
type = "hvm"
vcpus = 2
memory = 512
bios_path_override = "/usr/share/seabios/bios-256k.bin"
kernel = "/boot/vmlinuz"
ramdisk = "/root/u39/guest-initrd.gz"
cmdline = "console=ttyS0 earlyprintk=serial rdinit=/init u39_action=net_smoke"
pci = [ "0000:00:04.0" ]
serial = "pty"
on_reboot = "destroy"
on_crash = "destroy"
CFG
timeout 55 xl create -c /tmp/hvm-linux.cfg </dev/null 2>&1 | grep -E "GUEST|00:04|e1000e|eth|ens|enp|msi|MSI|bytes from|packets|Power|IR-PCI|interrupts" || true
xl destroy u39-hvm-linux 2>/dev/null || true
xl list
xl dmesg | grep -E "Assertion|BUG at|FATAL|Panic|DMAR.*fault|IOMMU.*fault" | head -n 10
echo STAGE_DONE
REMOTE
echo "ssh_rc=$?"
} 2>&1 | tee "$LOGDIR/${inst}.log"
cp "$BASE/runs/$inst/serial.log" "$LOGDIR/${inst}-serial.log"
