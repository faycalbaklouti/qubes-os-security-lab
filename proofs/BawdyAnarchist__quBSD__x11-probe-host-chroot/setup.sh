#!/bin/sh
# Lane B2F: quBSD-style layout on FreeBSD 14.5 (manual equivalent of Install/qubsd-install.sh install_rootjails/install_appjails)
set -ex
cd /root
kldload -n vmm 2>/dev/null || true
# Host: quBSD files (current main first; swapped per test)
cp -R src/new/usr/local/ /usr/local/
# rootjail datasets per defaults.base.conf (R_ZFS=zroot/qubsd, U_ZFS=zusr)
zfs list zroot/qubsd >/dev/null 2>&1 || zfs create -o atime=off -o mountpoint=/qubsd zroot/qubsd
if ! zpool list zusr >/dev/null 2>&1; then
  truncate -s 4G /root/zusr.img
  md=$(mdconfig -a -t vnode -f /root/zusr.img)
  zpool create -m /zusr zusr /dev/$md
fi
if ! zfs list zroot/qubsd/0base >/dev/null 2>&1; then
  zfs create -o atime=off -o mountpoint=/qubsd/0base -o qubsd:autosnap=true zroot/qubsd/0base
  tar -C /qubsd/0base -xf /root/base.txz
  mkdir -p /qubsd/0base/rw
  cp /etc/localtime /qubsd/0base/etc/ 2>/dev/null || true
  cp /etc/resolv.conf /qubsd/0base/etc/
  ASSUME_ALWAYS_YES=yes pkg -r /qubsd/0base install -y pkg xclock
  rm -f /qubsd/0base/etc/resolv.conf
  zfs snapshot zroot/qubsd/0base@INSTALL
fi
for c in 0base work worknoschg; do
  zfs list zusr/$c >/dev/null 2>&1 || zfs create -o atime=off -o mountpoint=/zusr/$c -o qubsd:autosnap=true zusr/$c
  mkdir -p /zusr/$c/rw/etc /zusr/$c/home/$c
done
# Cell configs: keep only our cells
D=/usr/local/etc/qubsd
rm -f $D/qubsd.conf.d/cells/* $D/jail.conf.d/jails/*
printf 'CLASS="rootjail"\nROOTENV="0base"\nSCHG="none"\nSECLVL="-1"\nP_ZFS="zusr"\nGATEWAY="none"\nIPV4="none"\n' > $D/qubsd.conf.d/cells/0base
printf 'CLASS="appjail"\nROOTENV="0base"\nTEMPLATE="0base"\nP_ZFS="zusr"\nGATEWAY="none"\nIPV4="none"\n' > $D/qubsd.conf.d/cells/work
printf 'CLASS="appjail"\nROOTENV="0base"\nTEMPLATE="0base"\nP_ZFS="zusr"\nGATEWAY="none"\nIPV4="none"\nSCHG="none"\n' > $D/qubsd.conf.d/cells/worknoschg
for c in 0base work worknoschg; do
  printf '%s {\n\t.include "/usr/local/etc/qubsd/jail.conf.d/base.conf";\n\t.include "/usr/local/etc/qubsd/jail.conf.d/path.conf";\n\tdevfs_ruleset="4";\n}\n' $c > $D/jail.conf.d/jails/$c
done
grep -q QUBSD /etc/jail.conf 2>/dev/null || printf '#QUBSD ADDED\n.include "/usr/local/etc/qubsd/jail.conf.d/jails/*";\n' >> /etc/jail.conf
zfs list -o name,mountpoint,origin -r zroot/qubsd zusr
