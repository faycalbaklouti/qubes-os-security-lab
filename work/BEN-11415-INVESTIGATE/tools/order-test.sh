#!/bin/sh
. /usr/share/grub/grub-mkconfig_lib
old_order () {
  l="$*"
  while [ "x$l" != "x" ]; do
    c=$(version_find_latest $l 2>/dev/null)
    echo "$c"
    l=$(echo $l | tr ' ' '\n' | grep -vx "$c" | tr '\n' ' ')
  done
}
new_order () {
  echo "$@" | tr ' ' '\n' | sed -e 's/\.old$/ 1/; / 1$/! s/$/ 2/' | version_sort -r | sed -e 's/ 1$/.old/; s/ 2$//'
}
cmp_lists () {
  name="$1"; shift
  old_order "$@" > /tmp/o.$$; new_order "$@" > /tmp/n.$$
  if cmp -s /tmp/o.$$ /tmp/n.$$; then echo "== $name: SAME"; cat /tmp/o.$$; else echo "== $name: DIFFERENT"; paste -d'|' /tmp/o.$$ /tmp/n.$$ | sed 's/|/   ||   /'; fi
  rm -f /tmp/o.$$ /tmp/n.$$
}
cmp_lists "lab xen list (AEM filter, glob order)" /boot/xen-4.22.0.config /boot/xen-4.22.0.gz /boot/xen-4.22.gz
cmp_lists "lab xen list (20_linux_xen filter)" /boot/xen-4.22.0.gz /boot/xen-4.22.gz
cmp_lists "ben kernels (glob order)" /boot/vmlinuz-6.18.59-1.qubes.27.fc41.x86_64 /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64 /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64 /boot/vmlinuz-7.3.1-1.qubes.30.fc41.x86_64 /boot/vmlinuz-7.4.0-0.rc6.1.qubes.1001.fc41.x86_64
cmp_lists "lab kernels" /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64 /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64
cmp_lists "two xen releases + symlinks + configs" /boot/xen-4.19.6.config /boot/xen-4.19.6.gz /boot/xen-4.19.gz /boot/xen-4.22.0.config /boot/xen-4.22.0.gz /boot/xen-4.22.gz
cmp_lists "xen.gz present" /boot/xen-4.22.0.gz /boot/xen-4.22.gz /boot/xen.gz
cmp_lists "old-suffixed kernel" /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64 /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64.old /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64
