#!/bin/bash
echo "== where"
echo "boot_id=$(cat /proc/sys/kernel/random/boot_id) hostname=$(hostname) date=$(date -u +%FT%TZ)"
echo "ksm_dom0=$(cat /sys/kernel/mm/ksm/run 2>/dev/null)"
cat /etc/qubes-release
echo "== packages"
rpm -q qubes-core-dom0 qubes-core-dom0-linux qubes-core-qrexec-dom0 python3-qubesadmin qubes-core-admin-client qubes-gui-daemon qubes-core-admin-addon-whonix qubes-core-admin-addon-kicksecure qubes-mgmt-salt-dom0-virtual-machines qubes-db-dom0 xen-hypervisor libvirt-daemon-driver-libxl python3-libvirt qubes-libvchan-xen 2>&1
uname -r
xl info | grep -E "xen_version|xen_extra|total_memory|free_memory|nr_cpus"
echo "== qubes"
qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM,LABEL 2>&1
echo "== global prefs"
qubes-prefs 2>&1
echo "== storage"
qvm-pool 2>&1
lvs --noheadings -o lv_name,lv_size,data_percent qubes_dom0 2>/dev/null | head -40
df -h / /var/lib/qubes 2>/dev/null
free -m | head -2
