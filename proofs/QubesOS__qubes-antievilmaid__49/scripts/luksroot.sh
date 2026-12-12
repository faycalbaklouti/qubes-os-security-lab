#!/bin/bash
# Move the root filesystem of the throwaway VM onto a LUKS2 volume (vdb), like a Qubes dom0 install.
set -euxo pipefail
cd /root/rpms && curl -sSfO https://yum.qubes-os.org/r4.3/current/host/fc41/rpm/scrypt-1.3.3-1.fc41.x86_64.rpm && rpm -K scrypt-1.3.3-1.fc41.x86_64.rpm
dnf -y -q install /root/rpms/scrypt-1.3.3-1.fc41.x86_64.rpm /root/rpms/tpm-extra-4.2.1-1.fc41.x86_64.rpm /root/rpms/trousers-changer-4.2.2-1.fc41.noarch.rpm
head -c 64 /dev/urandom > /root/luks.key; chmod 400 /root/luks.key
cryptsetup luksFormat --batch-mode --type luks2 --pbkdf pbkdf2 --pbkdf-force-iterations 1000 --key-file /root/luks.key /dev/vdb
LUUID=$(cryptsetup luksUUID /dev/vdb)
cryptsetup open /dev/vdb "luks-$LUUID" --key-file /root/luks.key
mkfs.ext4 -q "/dev/mapper/luks-$LUUID"
RUUID=$(blkid -s UUID -o value "/dev/mapper/luks-$LUUID")
mount "/dev/mapper/luks-$LUUID" /mnt
rsync -aAXHx / /mnt/
rsync -aAXHx /var/ /mnt/var/
rsync -aAXHx /home/ /mnt/home/
mkdir -p /mnt/proc /mnt/sys /mnt/dev /mnt/run /mnt/tmp /mnt/boot /mnt/mnt
grep -v -E '\s/(home|var)?\s' /etc/fstab > /mnt/etc/fstab.new
echo "UUID=$RUUID / ext4 defaults 1 1" >> /mnt/etc/fstab.new
mv /mnt/etc/fstab.new /mnt/etc/fstab
cat /mnt/etc/fstab
install -m 0400 /root/luks.key /mnt/etc/luks.key
echo "luks-$LUUID UUID=$LUUID /etc/luks.key" > /mnt/etc/crypttab
echo 'install_items+=" /etc/luks.key /etc/crypttab "' > /mnt/etc/dracut.conf.d/90-luks-key.conf
for d in dev proc sys run boot boot/efi; do mount --bind "/$d" "/mnt/$d"; done
chroot /mnt dracut -f --kver "$(uname -r)"
chroot /mnt lsinitrd "/boot/initramfs-$(uname -r).img" | grep -E 'crypttab|luks.key|systemd-cryptsetup$' || true
grubby --update-kernel=ALL --args="root=UUID=$RUUID rd.luks.uuid=luks-$LUUID enforcing=0" --remove-args="rootflags"
grubby --info=ALL | grep -E '^(args|kernel)'
for d in boot/efi boot run sys proc dev; do umount "/mnt/$d"; done
umount /mnt
echo "LUUID=$LUUID RUUID=$RUUID"
