#!/bin/bash
# r44-audit regression check of qubes-core-admin-linux#255 on the R4.4 development lab (installed qubes-core-dom0-linux,
# main f2120f6 here). The original proof showed that the stock and the patched hostonly initramfs differ only in
# etc/lvm/devices/system.devices, and that without that file the initrd's LVM activates a second disk's VG of the same
# name. This checks the R4.4 inputs of that mechanism: the dom0 devices file, the dracut module, and the initramfs.
L=/root/completion-20261212/r44-audit
exec > >(tee $L/check255-r44.log) 2>&1
echo "== $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) kernel $(uname -r) (nested lab r44, KSM on at L0)"
rpm -q qubes-core-dom0-linux dracut lvm2 kernel
M=/usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh
sha256sum $M; echo "(main f2120f6 module-setup.sh: f7c2f6b77dff7b3c)"
echo "### lines in 90qubes-udev/module-setup.sh that mention lvm or devices files:"; grep -nE 'lvm|devices' $M || echo "  (none)"
echo "### dom0 LVM devices file"
ls -l /etc/lvm/devices/system.devices; grep -v '^#' /etc/lvm/devices/system.devices
lvmconfig devices/use_devicesfile devices/devicesfile 2>&1
echo "### initramfs images"
for k in /boot/initramfs-*.img; do
  echo "-- $k ($(stat -c '%s bytes, %y' $k | cut -c1-40))"
  lsinitrd $k 2>/dev/null | awk '{print $NF}' | grep -E '^etc/lvm' | sed 's/^/   /'
  echo "   system.devices in image: $(lsinitrd $k 2>/dev/null | grep -c 'etc/lvm/devices/system.devices')"
  echo "   lvm.conf in image: $(lsinitrd -f etc/lvm/lvm.conf $k 2>/dev/null | grep -E '^\s*(use_devicesfile|devicesfile|global_filter|filter)\s*=' | tr '\n' ' ')"
done
echo "== done"
