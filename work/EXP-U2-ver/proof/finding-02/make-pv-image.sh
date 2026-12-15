#!/bin/bash
# build small PV header images (first 2 MiB of a PV) for the guest to write onto its own disk
set -ex
D=/srv/qubes-lab/runs/completion-20261212/EXP-U2-ver/pvimg; mkdir -p $D; cd $D
C='devices/use_devicesfile=0'
mk() { # vgname outfile
  rm -f $2.full; truncate -s 64M $2.full
  L=$(sudo losetup -f --show $2.full)
  sudo pvcreate --config "$C" -ff -y $L
  sudo vgcreate --config "$C" $1 $L
  sudo lvcreate --config "$C" -an -Zn -n vm-guestmade-private -L 8M $1
  sudo vgs --config "$C" -o vg_name,vg_uuid $1
  sudo vgchange --config "$C" -an $1
  sudo losetup -d $L
  head -c 2097152 $2.full > $2; rm -f $2.full
  sha256sum $2
}
mk u2v_guestvg pv-harmless.img
sudo vgs 2>&1 | head
sudo losetup -l | grep pvimg || echo "no leftover loop"
