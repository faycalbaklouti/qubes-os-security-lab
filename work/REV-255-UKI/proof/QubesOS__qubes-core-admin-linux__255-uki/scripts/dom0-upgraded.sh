#!/bin/bash
# upgraded.sh on|off: emulate the parts of an R4.2->R4.3 upgraded dom0 that this change touches: R4.2's lvm.conf kept,
# and an extra devices-file entry like the one qubes-dist-upgrade stage 5 can add for a qube's volatile volume
set -eu
case $1 in
on)
  cp -a /etc/lvm/lvm.conf /root/r255/lvm.conf.r43; cp -a /etc/lvm/devices/system.devices /root/r255/system.devices.r43
  install -m 0644 /root/r255/lvm.conf.r42 /etc/lvm/lvm.conf
  echo "IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt DEVNAME=/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt PVID=r255fakeVolatilePVidForUpgradeTst" >> /etc/lvm/devices/system.devices
  ;;
off)
  install -m 0644 /root/r255/lvm.conf.r43 /etc/lvm/lvm.conf; install -m 0600 /root/r255/system.devices.r43 /etc/lvm/devices/system.devices
  ;;
esac
sha256sum /etc/lvm/lvm.conf; cat /etc/lvm/devices/system.devices
pvs 2>&1 | head -5
dracut -f /boot/initramfs-6.18.66-2.qubes.fc41.x86_64.img 6.18.66-2.qubes.fc41.x86_64
lsinitrd -f etc/lvm/devices/system.devices /boot/initramfs-6.18.66-2.qubes.fc41.x86_64.img
echo "== dracut --print-cmdline"; dracut --print-cmdline 2>&1
