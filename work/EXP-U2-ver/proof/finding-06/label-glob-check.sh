#!/bin/bash
# EXP-U2-06: runs inside a throwaway Fedora 44 qube (root). Real udev properties, real refresh_another() text.
rpm -q qubes-utils util-linux systemd-udev
losetup -D 2>/dev/null; rm -f /root/l.img; truncate -s 32M /root/l.img
mkfs.ext4 -q -F -L 'A*B?C[1] D' /root/l.img
L=$(losetup -f --show /root/l.img); udevadm settle; sleep 1
echo "--- label on disk: $(blkid -o value -s LABEL $L)"
echo "--- udev properties of $L:"
udevadm info -q property $L | grep -E "^ID_FS_LABEL"
echo "--- refresh_another() as shipped (function text taken from /usr/lib/qubes/udev-block-add-change), with 'env' printing instead of re-running the script:"
sed -n '/^refresh_another() {/,/^}/p' /usr/lib/qubes/udev-block-add-change
cat > /root/h.sh <<'H'
#!/bin/bash
shopt -s nullglob
cd /
eval "$(sed -n '/^refresh_another() {/,/^}/p' /usr/lib/qubes/udev-block-add-change | sed 's|\$0$|/usr/bin/env|')"
refresh_another "$1" | grep -E "^(ID_FS_LABEL|ID_FS_LABEL_ENC|ID_FS_TYPE|DEVNAME)="
H
bash /root/h.sh /sys/class/block/$(basename $L)
echo "--- same with a label that has no glob character:"
e2label $L 'PLAIN-LABEL'; udevadm trigger --action=change $L; udevadm settle; sleep 1
bash /root/h.sh /sys/class/block/$(basename $L)
losetup -d $L; rm -f /root/l.img /root/h.sh
