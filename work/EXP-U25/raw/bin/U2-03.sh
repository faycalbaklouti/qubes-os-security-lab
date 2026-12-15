set -u
echo "## where: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ) tag=U2-after-stage3-before-reboot"
rpm -q qubes-release qubes-dist-upgrade lvm2 2>&1 | paste -sd' '
echo "## stage 2-3 output (filtered: stage markers, warnings, errors, devices lines)"
tr '\r' '\n' < /root/u25/upg2-stage23.out | sed 's/\x1b\[[0-9;?]*[A-Za-z]//g' | grep -a -E '^(---> |start |stage|INFO|WARNING|ERROR|Error|Complete!|## )|devices|Added' | uniq
echo "## /etc/lvm/devices/system.devices"
ls -la --time-style=full-iso /etc/lvm/devices/ 2>&1; cat /etc/lvm/devices/system.devices 2>&1
echo "## lvmconfig"; lvmconfig --typeconfig full devices/use_devicesfile devices/scan_lvs devices/global_filter 2>&1
echo "## running: $(qvm-ls --running --raw-list | paste -sd' ')"
qvm-run -p -u root sys-net 'dmesg | grep u25' 2>&1
echo "## pvs --nohints (devices file in use)"
pvs --nohints -o pv_name,vg_name,pv_uuid 2>&1
echo "## pvs --nohints --devicesfile '' (no devices file, shows what the file hides)"
pvs --nohints --devicesfile '' -o pv_name,vg_name,pv_uuid 2>&1
echo "## re-enable the lab's serial console (stage 3 preset-all disabled it)"
systemctl enable serial-getty@hvc1 2>&1; systemctl is-enabled serial-getty@hvc1
grep -c 'console=none' /etc/default/grub /boot/grub2/grub.cfg 2>&1 | paste -sd' '
