set -u
echo "## where: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
mkdir -p /mnt/u25pkgs; mountpoint -q /mnt/u25pkgs || mount -o ro LABEL=U25PKGS /mnt/u25pkgs
P=/mnt/u25pkgs/fix7000-patched/qubes-core-dom0-linux-4.3.26-1.1.u25.fc41.x86_64.rpm
sha256sum $P
echo "before: $(rpm -q qubes-core-dom0-linux) rules=$(sha256sum /usr/lib/udev/rules.d/00-qubes-ignore-devices.rules | cut -c1-16)"
rpm -Uvh $P 2>&1 | tail -3
udevadm control --reload
echo "now: $(rpm -q qubes-core-dom0-linux) rules=$(sha256sum /usr/lib/udev/rules.d/00-qubes-ignore-devices.rules | cut -c1-16)"
rpm -V qubes-core-dom0-linux && echo "rpm -V clean"
sed -n '/qubes-devices-check-export"$/,/qubes-ignore-devices-end"$/p' /usr/lib/udev/rules.d/00-qubes-ignore-devices.rules
umount /mnt/u25pkgs
