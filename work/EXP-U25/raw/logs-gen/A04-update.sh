set -u
echo "## where: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
echo "## attacker qubes running: $(qvm-ls --running --raw-list | grep e2e-u25 | paste -sd' ')"
echo "## before: $(rpm -q kernel | paste -sd' ') | $(rpm -q qubes-core-dom0 qubes-core-dom0-linux lvm2 dracut | paste -sd' ')"
ls -la /boot/initramfs-* /boot/grub2/grub.cfg
DEVS="$(ls /dev/loop[0-9]*)" bash /root/u25/bin/audit-arm.sh | tail -2
echo "## full dom0 update incl. security-testing (regenerates initramfs and GRUB for the new kernel)"
qubes-dom0-update -y --enablerepo=qubes-dom0-security-testing > /root/u25/A04-dom0-update.log 2>&1
echo "update rc=$?"
grep -E '^(Upgrading|Installing|Complete|Error|Transaction)|kernel-|dracut|grub2-mkconfig|Generating grub' /root/u25/A04-dom0-update.log | head -40
echo "## after: $(rpm -q kernel | paste -sd' ') | $(rpm -q qubes-core-dom0 qubes-core-dom0-linux lvm2 dracut | paste -sd' ')"
ls -la /boot/initramfs-* /boot/grub2/grub.cfg
bash /root/u25/bin/audit-report.sh
NEWK=$(rpm -q kernel --qf '%{VERSION}-%{RELEASE}.%{ARCH}\n' | sort -V | tail -1)
echo "## new initramfs $NEWK: dracut modules and storage config"
lsinitrd /boot/initramfs-$NEWK.img 2>/dev/null | grep -E '^dracut modules:' -A60 | grep -E 'lvm|mdraid|btrfs|dm$|crypt|qubes' | paste -sd' '
lsinitrd /boot/initramfs-$NEWK.img 2>/dev/null | grep -E 'etc/lvm|system.devices|cmdline.d|mdadm.conf' 
lsinitrd -f etc/cmdline.d/90lvm.conf /boot/initramfs-$NEWK.img 2>/dev/null; lsinitrd -f etc/cmdline.d/90crypt.conf /boot/initramfs-$NEWK.img 2>/dev/null
echo "## grub.cfg dom0 entries now"
grep -E '^\s*(multiboot2?|module2?)\s' /boot/grub2/grub.cfg | head -6
TAG=A-after-full-update bash /root/u25/bin/dom0-observe.sh
