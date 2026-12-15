#!/bin/bash
exec 2>&1
echo "=== EXP-U51 00-inventory $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"

rpm -q qubes-core-dom0 qubes-core-dom0-linux qubes-core-admin-client qubes-core-qrexec-dom0 qubes-mgmt-salt-dom0-virtual-machines qubes-mgmt-salt-dom0-qvm qubes-mgmt-salt qubes-mgmt-salt-dom0-update xen libvirt-daemon-driver-libxl qubes-usb-proxy-dom0 qubes-input-proxy qubes-desktop-linux-manager qubes-manager lvm2 kernel kernel-latest grub2-xen-pvh qubes-gui-daemon qubes-utils 2>&1
uname -r; xl info | grep -E "xen_version|virt_caps|xen_commandline"
xl dmesg | grep -i -E "iommu|vt-d|intremap|interrupt remap" | head -15
echo "--- lspci"; lspci -nn
echo "--- pciback"; ls /sys/bus/pci/drivers/pciback/ | grep 0000
for d in /sys/bus/pci/devices/*; do printf "%s reset_method=%s\n" "$(basename $d)" "$(cat $d/reset_method 2>/dev/null)"; done
echo "--- qvm-ls"; qvm-ls --format=simple 2>/dev/null || qvm-ls
echo "--- qvm-pci"; qvm-pci
echo "--- sys-usb"; qvm-prefs sys-usb | grep -E "virt_mode|kernel |memory|maxmem|autostart|template "; qvm-device pci list sys-usb; qvm-pci list --all 2>/dev/null | head
echo "--- pools"; qvm-pool; qvm-volume info sys-firewall:private | head -20
echo "--- lvm devices file"; cat /etc/lvm/devices/system.devices 2>&1; lvmconfig --typeconfig full devices/use_devicesfile devices/scan_lvs devices/global_filter 2>&1
echo "--- disks"; lsblk -o NAME,SIZE,TYPE,SERIAL,MOUNTPOINT | head -30
echo "--- prefs"; qubes-prefs
echo "--- policy dir"; ls /etc/qubes/policy.d/ /etc/qubes/policy.d/include/
free -m; xl info | grep -E "total_memory|free_memory"

