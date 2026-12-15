#!/bin/bash
exec > /root/completion-20261212/EXP-U51/logs/71-secondary-guest-vg.log 2>&1
echo "=== EXP-U51 71-secondary-guest-vg $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"

set -u
L=/root/completion-20261212/EXP-U51
D=/dev/sdb; U=$(blkid -o value -s UUID $D); N=luks-$U; Q=e2e-exp-u51-hdd
echo "### build an LVM header (PV + VG named 'qubes', like the page's secondary VG) without touching dom0's devices file"
truncate -s 16M $L/u51-vg.img; LO=$(losetup -f --show $L/u51-vg.img)
pvcreate --devicesfile "" -ff -y $LO >/dev/null; vgcreate --devicesfile "" qubes $LO >/dev/null; vgs --devicesfile "" qubes 2>&1 | tail -1
dd if=$LO of=$L/u51-vg-head.bin bs=1M count=2 status=none; losetup -d $LO; rm -f $L/u51-vg.img; ls -l $L/u51-vg-head.bin
diff <(grep -v '^#' $L/system.devices.orig | grep IDTYPE) <(grep -v '^#' /etc/lvm/devices/system.devices | grep IDTYPE | grep -v 'PVID=\.$') && echo "devices file entries: unchanged by the blob build (stale PVID=. line from the first run ignored)"
printf 'qubeslab' | cryptsetup open $D $N -
for VARIANT in lvm btrfs; do
  echo "##### variant: $VARIANT"
  if [ $VARIANT = lvm ]; then
    pvcreate -ff -y /dev/mapper/$N >/dev/null; vgcreate qubes /dev/mapper/$N >/dev/null; lvcreate -T -n poolhd0 -l +100%FREE qubes >/dev/null
    qvm-pool add poolhd0_qubes lvm_thin -o volume_group=qubes -o thin_pool=poolhd0 -o revisions_to_keep=2
  else
    wipefs -a -q /dev/mapper/$N; mkfs.btrfs -q -f -L u51data /dev/mapper/$N; mkdir -p /mnt/new_qube_storage; mount /dev/mapper/$N /mnt/new_qube_storage -o compress=zstd; btrfs subvolume create /mnt/new_qube_storage/qubes >/dev/null
    qvm-pool add poolhd0_qubes file-reflink -o dir_path=/mnt/new_qube_storage/qubes -o revisions_to_keep=2
  fi
  qvm-create -P poolhd0_qubes --label red -t fedora-44-xfce $Q; qvm-prefs $Q netvm ''; qvm-prefs $Q memory 600; qvm-prefs $Q maxmem 0; qvm-prefs $Q qrexec_timeout 600
  qvm-start $Q 2>&1 | tail -1
  echo "--- the qube writes the header over its whole volatile volume (xvdc)"
  timeout 600 qvm-run -p --no-gui -u root $Q 'swapoff -a; dd of=/dev/xvdc bs=1M conv=fsync status=none && echo written' < $L/u51-vg-head.bin 2>&1
  [ $VARIANT = btrfs ] && { echo "--- the qube's volumes in dom0:"; losetup -a | grep new_qube_storage | sed 's/^/    /'; }
  echo "--- pvs (dom0, devices file in effect)"; pvs --nohints 2>&1
  echo "--- pvs --devicesfile \"\" (everything LVM can see)"; pvs --nohints --devicesfile "" 2>&1
  if [ $VARIANT = lvm ]; then echo "--- a second qube in the secondary pool while the guest VG exists"; qvm-create -P poolhd0_qubes --label red -t fedora-44-xfce $Q-2; echo "create rc=$?"; qvm-remove -f $Q-2 >/dev/null 2>&1; fi
  qvm-shutdown --wait $Q; qvm-remove -f $Q; qvm-pool remove poolhd0_qubes
  if [ $VARIANT = lvm ]; then vgremove -y qubes >/dev/null; pvremove -y /dev/mapper/$N >/dev/null; else umount /mnt/new_qube_storage; fi
done
cryptsetup close $N; rm -f $L/u51-vg-head.bin
echo "### restore dom0's devices file and crypttab to the originals"; cp $L/system.devices.orig /etc/lvm/devices/system.devices; cp $L/crypttab.orig /etc/crypttab
diff $L/system.devices.orig /etc/lvm/devices/system.devices && echo "devices file restored"; pvs --nohints 2>&1 | tail -n +2

echo "=== END 71-secondary-guest-vg $(date -u +%FT%TZ)"
touch /root/completion-20261212/EXP-U51/logs/71-secondary-guest-vg.done
