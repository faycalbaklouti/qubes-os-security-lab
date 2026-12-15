#!/bin/sh
# Old helper order against the fix's sort (every name gets '.~2', '.old.~2' becomes '.~1', version_sort, tac,
# markers removed), over every non-empty subset of each pool; also checks that each input name comes back exactly once.
. /usr/share/grub/grub-mkconfig_lib
old_latest () { version_find_latest "$@" 2>/dev/null; }
order () {
  l="$*"; o=
  while [ "x$l" != "x" ]; do
    c=`old_latest $l`
    o="$o $c"
    l=`echo $l | tr ' ' '\n' | grep -vxF "$c" | tr '\n' ' '`
  done
  echo $o
}
sort_newest_first ()
{
    echo "$@" | tr ' ' '\n' | sed -e 's/$/.~2/; s/\.old\.~2$/.~1/' | version_sort | tac | sed -e 's/\.~1$/.old/; s/\.~2$//'
}
subsets () {
  name=$1; shift
  n=$#; total=0; d=0; lost=0; i=1
  while [ $i -lt $((1 << n)) ]; do
    s=; k=0
    for x in "$@"; do
      if [ $(( (i >> k) & 1 )) = 1 ]; then s="$s $x"; fi
      k=$((k + 1))
    done
    a=`order $s`; b=`sort_newest_first $s | tr '\n' ' ' | sed -e 's/ $//'`
    total=$((total + 1))
    if [ "$a" != "$b" ]; then d=$((d + 1)); [ $d -le 3 ] && { echo "  differs: old: $a"; echo "           new: $b"; }; fi
    if [ "$(echo $s | tr ' ' '\n' | sort)" != "$(sort_newest_first $s | sort)" ]; then lost=$((lost + 1)); fi
    i=$((i + 1))
  done
  echo "$name: $total lists; order differs from the old helper in $d; lists where a name is lost or doubled: $lost"
}
cat /proc/sys/kernel/random/boot_id; rpm -q grub2-tools coreutils; date -u +%FT%TZ
subsets "Xen names Qubes installs" /boot/xen-4.19.6.gz /boot/xen-4.19.6.config /boot/xen-4.19.gz /boot/xen-4.19.6~debug.gz /boot/xen-4.22.0.gz /boot/xen-4.22.0.config /boot/xen-4.22.gz /boot/xen-4.22.0~debug.gz /boot/xen-4.22.0~debug.config
subsets "Xen names with .old copies" /boot/xen-4.19.6.gz /boot/xen-4.19.6.gz.old /boot/xen-4.19.gz /boot/xen-4.22.0.gz /boot/xen-4.22.0.gz.old /boot/xen-4.22.0.config /boot/xen-4.22.gz /boot/xen-4.22.0~debug.gz
subsets "kernel names" /boot/vmlinuz-6.1.75-1.qubes.fc37.x86_64 /boot/vmlinuz-6.12.59-1.qubes.fc41.x86_64 /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64 /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64 /boot/vmlinuz-6.6.110-1.qubes.fc41.x86_64 /boot/vmlinuz-7.3.1-1.qubes.30.fc41.x86_64 /boot/vmlinuz-7.4.0-0.rc6.1.qubes.1001.fc41.x86_64
subsets "kernel names with .old copies" /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64 /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64.old /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64 /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64.old /boot/vmlinuz-7.3.1-1.qubes.30.fc41.x86_64 /boot/vmlinuz-7.3.1-1.qubes.30.fc41.x86_64.old /boot/vmlinuz-6.12.59-1.qubes.fc41.x86_64
subsets "names that look like markers" /boot/vmlinuz-6.12~old /boot/vmlinuz-6.12.old /boot/vmlinuz-6.12 /boot/vmlinuz-6.12.~1 /boot/vmlinuz-6.12.~2 /boot/vmlinuz-6.12.old.~2
date -u +%FT%TZ
