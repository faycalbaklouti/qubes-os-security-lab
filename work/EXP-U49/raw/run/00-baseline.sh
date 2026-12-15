echo "### 00-baseline $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab-u49-on-e2e1 KSM=on-at-L0"

rpm -q qubes-core-dom0 qubes-core-dom0-linux qubes-core-admin-client systemd-udev lvm2 util-linux kernel xen-hypervisor 2>&1
rpm -qa | grep -i -E "zfs|spl|dkms|kernel-devel|kernel-latest" | sort
echo "--- xl info"; xl info | grep -E "xen_version|total_memory|free_memory|nr_cpus"
echo "--- qvm-ls"; qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM,MEMORY 2>&1 | column -t -s'|'
echo "--- pools"; qvm-pool ls 2>&1; qubes-prefs default_pool 2>&1
echo "--- lsblk"; lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINT | head -40
echo "--- lvm"; ls -la /etc/lvm/devices/ 2>&1; cat /etc/lvm/devices/system.devices 2>&1; lvmconfig devices/use_devicesfile devices/scan_lvs devices/global_filter 2>&1
echo "--- mem"; free -m | head -2; cat /proc/cmdline; xl list
echo "--- repos"; ls /etc/yum.repos.d/; grep -n -E "^\[|enabled" /etc/yum.repos.d/qubes-dom0.repo | head -40
echo "--- udev rules"; ls /usr/lib/udev/rules.d/ | grep -i -E "qubes|zvol|zfs|lvm|md-|btrfs|persistent-storage|dm"; ls -la /usr/lib/udev/zvol_is_qubes_volume
sha256sum /usr/lib/udev/rules.d/11-qubes-ignore-zvol-devices.rules /usr/lib/udev/zvol_is_qubes_volume /usr/lib/udev/rules.d/00-qubes-ignore-devices.rules
echo "--- updatevm"; qubes-prefs updatevm; qubes-prefs default_netvm; qubes-prefs clockvm

