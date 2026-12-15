set -u
echo "## where: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
echo "## planted qubes running: $(qvm-ls --running --raw-list | grep e2e-u25 | paste -sd' ')"
mkdir -p /mnt/u25pkgs; mount -o ro LABEL=U25PKGS /mnt/u25pkgs && ls -la /mnt/u25pkgs
cd /mnt/u25pkgs
echo "## signature check with dom0's keyring"
rpm -K kernel-6.18.66-2.qubes.fc41.x86_64.rpm kernel-modules-6.18.66-2.qubes.fc41.x86_64.rpm qubes-core-dom0-linux-kernel-install-4.3.26-1.fc41.x86_64.rpm
echo "## before: $(rpm -q kernel qubes-core-dom0-linux-kernel-install | paste -sd' ')"; ls -la /boot/initramfs-* /boot/grub2/grub.cfg
DEVS="$(ls /dev/loop[0-9]*)" bash /root/u25/bin/audit-arm.sh 2>&1 | grep -v 'Old style' | tail -1
echo "## install (kernel-install plugins run dracut and grub2-mkconfig)"
rpm -Uvh qubes-core-dom0-linux-kernel-install-4.3.26-1.fc41.x86_64.rpm 2>&1 | tail -3
rpm -ivh kernel-modules-6.18.66-2.qubes.fc41.x86_64.rpm kernel-6.18.66-2.qubes.fc41.x86_64.rpm 2>&1 | tail -8
echo "install rc=$?"
echo "## after: $(rpm -q kernel qubes-core-dom0-linux-kernel-install | paste -sd' ')"; ls -la /boot/initramfs-* /boot/grub2/grub.cfg
bash /root/u25/bin/audit-report.sh
echo "## audit: processes outside this hvc1 session that opened a guest loop device or ran a watched binary"
journalctl --since="$(cat /root/u25/audit-armed-at)" _TRANSPORT=audit --no-pager -o cat 2>/dev/null | grep -E 'key="u25(dev|exec)"' | grep -v 'tty=hvc1' | grep -oE 'comm="[^"]*" exe="[^"]*" key="[^"]*"' | sort | uniq -c
echo "## the same, including this session (rpm scriptlets run from it)"
journalctl --since="$(cat /root/u25/audit-armed-at)" _TRANSPORT=audit --no-pager -o cat 2>/dev/null | grep -E 'key="u25(dev|exec)"' | grep -oE 'comm="[^"]*" exe="[^"]*" key="[^"]*"' | sort | uniq -c
echo "## new initramfs: dracut modules, lvm/md config inside"
lsinitrd /boot/initramfs-6.18.66-2.qubes.fc41.x86_64.img 2>/dev/null | grep -E '^dracut modules:' -A60 | grep -E 'lvm|mdraid|btrfs|^dm$|crypt|qubes' | paste -sd' '
lsinitrd /boot/initramfs-6.18.66-2.qubes.fc41.x86_64.img 2>/dev/null | grep -E 'etc/lvm|system.devices|mdadm|cmdline.d'
echo "## grub.cfg dom0 entries"
grep -E '^\s*(multiboot2?|module2?)\s' /boot/grub2/grub.cfg | head -4
cd /; umount /mnt/u25pkgs
TAG=A-after-kernel-install bash /root/u25/bin/dom0-observe.sh 2>&1 | grep -v 'ignored null byte' | sed -n '/## pvs/,/## lvm online/p'
