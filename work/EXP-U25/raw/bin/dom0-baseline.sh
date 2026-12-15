echo "## where: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
echo "## kernel/xen: $(uname -r) $(xl info xen_version 2>/dev/null) total_memory=$(xl info total_memory 2>/dev/null)"
echo "## packages"
rpm -q qubes-release qubes-core-dom0 qubes-core-dom0-linux qubes-core-admin-client qubes-utils lvm2 btrfs-progs systemd-udev util-linux udisks2 mdadm dracut kernel xen-hypervisor grub2-tools os-prober device-mapper-multipath audit 2>&1
echo "## mounts"
findmnt -o TARGET,SOURCE,FSTYPE,OPTIONS / /boot /var/lib/qubes 2>&1
lsblk -o NAME,TYPE,SIZE,FSTYPE,MOUNTPOINTS 2>&1 | grep -v loop
echo "## btrfs"
btrfs filesystem show 2>&1; btrfs subvolume list / 2>&1 | head
echo "## lvm devices file"
ls -la /etc/lvm/devices/ 2>&1; cat /etc/lvm/devices/system.devices 2>&1
echo "## lvmconfig (full config values)"
lvmconfig --typeconfig full devices/use_devicesfile devices/devicesfile devices/scan_lvs devices/global_filter devices/filter devices/multipath_component_detection devices/md_component_detection global/event_activation 2>&1
echo "## lvmconfig diff from defaults"
lvmconfig --typeconfig diff 2>&1
echo "## pools"
qvm-pool list 2>&1
for p in $(qvm-pool list 2>/dev/null | awk 'NR>1{print $1}'); do echo "-- $p"; qvm-pool info "$p" 2>&1; done
echo "## cmdlines"
cat /proc/cmdline; xl info xen_commandline 2>/dev/null; grep -E '^GRUB' /etc/default/grub
echo "## loop max_part: $(cat /sys/module/loop/parameters/max_part 2>&1)"
echo "## units"
systemctl is-enabled lvm2-monitor.service lvm2-lvmpolld.socket mdmonitor.service udisks2.service multipathd.service auditd.service 2>&1 | paste -sd' '
echo "## udev rules present"
ls /usr/lib/udev/rules.d/ | grep -E 'qubes|lvm|md-raid|btrfs|udisks|dm' | paste -sd' '
echo "## qubes"
qvm-ls --raw-data --fields name,class,state,template,netvm 2>&1
