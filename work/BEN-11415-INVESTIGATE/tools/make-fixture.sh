#!/bin/sh
set -e
W=/root/completion-20261212/BEN-11415-INVESTIGATE
FB=$W/fakeboot-ben
rm -rf "$FB"
mkdir -p "$FB"
cp -a /boot/grub2 "$FB/"
cp -a /boot/xen-4.22.0.gz /boot/xen-4.22.0.config "$FB/"
ln -s xen-4.22.0.gz "$FB/xen-4.22.gz"
for v in 7.4.0-0.rc6.1.qubes.1001.fc41.x86_64 7.3.1-1.qubes.30.fc41.x86_64 6.18.66-2.qubes.33.fc41.x86_64 6.18.66-1.qubes.32.fc41.x86_64 6.18.59-1.qubes.27.fc41.x86_64; do
  : > "$FB/vmlinuz-$v"
  cp /boot/config-6.18.66-2.qubes.33.fc41.x86_64 "$FB/config-$v"
  : > "$FB/initramfs-$v.img"
done
ls -la "$FB"
