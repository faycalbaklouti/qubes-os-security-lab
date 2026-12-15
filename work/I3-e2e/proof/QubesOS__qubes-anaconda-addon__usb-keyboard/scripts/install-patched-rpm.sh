#!/bin/bash
# install-patched-rpm.sh <overlay.qcow2> : installs the patched qubes-anaconda-addon RPM into the target root of
# an installed (not yet booted) Qubes OS disk, with rpm --root from a Fedora 41 container. Prints versions and hashes.
set -euo pipefail
DISK=$1
R=/srv/e2e/runs/i3
NBD=/dev/nbd7
MNT=/mnt/i3root
LVMCFG='devices{filter=["a|^/dev/mapper/i3luks$|","r|.*|"] use_devicesfile=0}'
F=usr/share/anaconda/addons/org_qubes_os_initial_setup/gui/spokes/qubes_os.py
cleanup() {
  set +e
  mountpoint -q $MNT && sudo umount $MNT
  sudo vgchange --config "$LVMCFG" -an >/dev/null 2>&1
  [ -e /dev/mapper/i3luks ] && sudo cryptsetup close i3luks
  sudo qemu-nbd -d $NBD >/dev/null
}
trap cleanup EXIT
sudo modprobe nbd max_part=16
sudo qemu-nbd -f qcow2 -c $NBD "$DISK"
sleep 2; sudo partprobe $NBD || true; sleep 1
lsblk -o NAME,SIZE,FSTYPE,LABEL $NBD
P=$(sudo blkid -t TYPE=crypto_LUKS -o device ${NBD}p* | head -1)
echo "LUKS partition: $P"
printf qubeslab | sudo cryptsetup open "$P" i3luks -d -
sudo vgscan --config "$LVMCFG" >/dev/null
VG=$(sudo pvs --config "$LVMCFG" --noheadings -o vg_name /dev/mapper/i3luks | tr -d ' ')
sudo lvs --config "$LVMCFG" "$VG"
sudo vgchange --config "$LVMCFG" -ay "$VG" >/dev/null
sudo mkdir -p $MNT
sudo mount /dev/$VG/root $MNT
grep -v '^#' $MNT/etc/selinux/config | grep . || true
echo "== before"
sudo podman run --rm --privileged -v $MNT:/target -v $R/build/out/patched:/pkg:ro registry.fedoraproject.org/fedora:41 bash -c "
  set -e
  rpm --root /target -q qubes-anaconda-addon
  sha256sum /target/$F
  echo '== rpm --root /target -Uvh /pkg/*.rpm'
  rpm --root /target -Uvh /pkg/*.rpm
  echo '== after'
  rpm --root /target -q qubes-anaconda-addon
  sha256sum /target/$F
  rpm --root /target -V qubes-anaconda-addon && echo 'rpm -V: OK'
  grep -n 'allow_usb_keyboard = (' -A2 /target/$F
"
sync
