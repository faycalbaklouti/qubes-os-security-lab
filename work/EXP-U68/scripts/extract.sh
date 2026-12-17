#!/bin/bash
set -eu
L=/srv/lanes/EXP-U68/live; cd $L
B43=https://yum.qubes-os.org/r4.3/current-testing/dom0/fc41/rpm
M=kernel-modules-6.18.66-2.qubes.fc41.x86_64.rpm
[ -f rpms/$M ] || curl -sf --max-time 900 -o rpms/$M $B43/$M
for v in 4.19.6-7 4.19.6-9 4.22.0-1.18; do
  rm -rf root-$v; mkdir -p root-$v
  for p in xen-libs xen-runtime xen-hypervisor xen-licenses; do (cd root-$v && rpm2cpio ../rpms/$p-$v.fc41.x86_64.rpm | cpio -idm --quiet); done
  ls root-$v/boot/ | grep -E "^xen" | tr '\n' ' '; echo " <- $v"
done
rm -rf mods; mkdir -p mods; (cd mods && rpm2cpio ../rpms/$M | cpio -idm --quiet --no-absolute-filenames './lib/modules/*/kernel/drivers/xen/*' './lib/modules/*/modules.*')
find mods -name "*.ko*" | sed 's|.*/||' | tr '\n' ' '; echo
