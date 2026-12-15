echo "### 03-dom0-update $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab-u49-on-e2e1 KSM=on-at-L0"

timeout 2400 qubes-dom0-update --enablerepo=qubes-dom0-security-testing -y 2>&1 | tail -45
echo "--- after"
rpm -q kernel kernel-devel kernel-qubes-vm qubes-core-dom0 qubes-core-dom0-linux
grep -E "^(GRUB_DEFAULT|GRUB_CMDLINE)" /etc/default/grub; grubby --default-kernel 2>/dev/null
ls /boot | head -30

