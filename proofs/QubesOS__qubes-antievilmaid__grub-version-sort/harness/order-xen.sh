#!/bin/sh
# Compare, for every non-empty subset of the Xen file names Qubes installs in /boot
# (xen-hypervisor: X.Y.Z.gz, X.Y.Z.config, the X.Y.gz alias; xen-hypervisor-debug: X.Y.Z~debug.gz, X.Y.Z~debug.config),
# the order the old helper gives with the order of the fix's pick (ascending version_sort, last line).
. /usr/share/grub/grub-mkconfig_lib
old_latest () { version_find_latest "$@" 2>/dev/null; }
new_latest () { echo $* | tr ' ' '\n' | version_sort | tail -n 1; }
order () {
  f=$1; shift; l="$*"; o=
  while [ "x$l" != "x" ]; do
    c=`$f $l`
    o="$o $c"
    l=`echo $l | tr ' ' '\n' | grep -vx $c | tr '\n' ' '`
  done
  echo $o
}
cat /proc/sys/kernel/random/boot_id; rpm -q grub2-tools coreutils; date -u +%FT%TZ
set -- /boot/xen-4.19.6.gz /boot/xen-4.19.6.config /boot/xen-4.19.gz /boot/xen-4.19.6~debug.gz /boot/xen-4.22.0.gz /boot/xen-4.22.0.config /boot/xen-4.22.gz /boot/xen-4.22.0~debug.gz /boot/xen-4.22.0~debug.config
n=$#; total=0; d=0; i=1
while [ $i -lt $((1 << n)) ]; do
  s=; k=0
  for x in "$@"; do
    if [ $(( (i >> k) & 1 )) = 1 ]; then s="$s $x"; fi
    k=$((k + 1))
  done
  a=`order old_latest $s`; b=`order new_latest $s`
  total=$((total + 1))
  if [ "$a" != "$b" ]; then d=$((d + 1)); [ $d -le 5 ] && { echo "  differs: old: $a"; echo "           new: $b"; }; fi
  i=$((i + 1))
done
echo "Xen names Qubes installs: $total lists; the fix's pick differs from the old helper in $d"
date -u +%FT%TZ
