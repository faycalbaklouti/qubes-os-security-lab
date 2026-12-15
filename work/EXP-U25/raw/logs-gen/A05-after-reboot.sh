set -u
echo "## where: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ) uptime=$(cut -d' ' -f1 /proc/uptime)s"
echo "## kernel $(uname -r), cmdline: $(cat /proc/cmdline)"
echo "## autostart qubes: $(for q in $(qvm-ls --raw-list); do [ "$(qvm-prefs $q autostart 2>/dev/null)" = True ] && echo -n "$q "; done)"
echo "## running: $(qvm-ls --running --raw-list | paste -sd' ')"
echo "## boot journal: lvm, md, btrfs, udev messages mentioning loop devices, multipath"
journalctl -b --no-pager -o short-monotonic 2>/dev/null | grep -i -E 'lvm|pvscan|vgchange|md/raid|mdadm|md[0-9]+:|btrfs|multipath|loop[0-9]+.*(TYPE|probe|LVM|btrfs|raid)' | grep -v -E 'audit|systemd\[1\]: (Started|Starting|Finished|Stopped)' | tail -40
echo "## lvm2-monitor and lvm units this boot"
systemctl status lvm2-monitor.service --no-pager 2>&1 | head -6
journalctl -b -u lvm2-monitor -u 'lvm-activate-*' -u 'lvm2-pvscan@*' --no-pager 2>&1 | tail -10
echo "## the initramfs that booted this kernel"
lsinitrd /boot/initramfs-$(uname -r).img 2>/dev/null | grep -E '^dracut modules:' -A60 | grep -E 'lvm|mdraid|btrfs|dm$|crypt|qubes' | paste -sd' '
TAG=A-after-reboot bash /root/u25/bin/dom0-observe.sh 2>&1 | grep -v 'ignored null byte'
