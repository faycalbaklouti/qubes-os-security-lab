#!/bin/bash
# EXP-U25: build the metadata images a qube writes onto its own volumes (first MiBs of each device).
#   mkblobs.sh [btrfs-fsid-to-copy]
set -eux
D=/srv/qubes-lab/runs/EXP-U25/blobs; mkdir -p $D; cd $D
C='devices/use_devicesfile=0'
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
pvimg() { # vgname lvname outfile
  rm -f $3.full; truncate -s 64M $3.full
  L=$(sudo losetup -f --show $3.full)
  sudo pvcreate --config "$C" -ff -y $L
  sudo vgcreate --config "$C" $1 $L
  sudo lvcreate --config "$C" -an -Zn -n $2 -L 8M $1
  sudo vgs --config "$C" -o vg_name,vg_uuid,pv_count,lv_count $1
  sudo vgchange --config "$C" -an $1
  sudo losetup -d $L
  head -c 2097152 $3.full > $3; rm -f $3.full
}
[ -s pv-u25-guestvg.img ] || pvimg u25_guestvg vm-guestmade-private pv-u25-guestvg.img
[ -s pv-qubes_dom0.img ] || pvimg qubes_dom0 root pv-qubes_dom0.img
if [ ! -s md-u25.img ]; then
  rm -f md.full; truncate -s 64M md.full
  L=$(sudo losetup -f --show md.full)
  yes | sudo mdadm --create /dev/md/u25guest --run --homehost=u25guest --name=u25guest --metadata=1.2 --level=1 --raid-devices=2 $L missing
  sudo mdadm --detail /dev/md/u25guest | head -20
  sudo mdadm --stop /dev/md/u25guest
  sudo losetup -d $L
  head -c 2097152 md.full > md-u25.img; rm -f md.full
fi
FSID=${1:-}
if [ -n "$FSID" ] && [ ! -s btrfs-fsid-$FSID.img ]; then
  rm -f b.full; truncate -s 256M b.full
  mkfs.btrfs -q -f -U "$FSID" -L u25guest b.full
  btrfs inspect-internal dump-super b.full | grep -E '^(fsid|label|generation|dev_item.devid)'
  head -c 4194304 b.full > btrfs-fsid-$FSID.img; rm -f b.full
fi
sha256sum *.img
