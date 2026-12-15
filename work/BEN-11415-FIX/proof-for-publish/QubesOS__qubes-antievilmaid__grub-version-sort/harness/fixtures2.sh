#!/bin/sh
# Builds fake /boot layouts under /boot/aem-grub-test (same filesystem as /boot, so grub-probe answers as for /boot).
# Kernels are empty files with a real config (the script only checks CONFIG_XEN_DOM0); Xen files are copies of the installed one.
set -e
F=/boot/aem-grub-test
XEN=$(ls /boot/xen-*.gz | grep -v -e '~debug' | xargs -n1 readlink -f | sort -u | tail -n 1)
XV=$(basename "$XEN" .gz | sed -e 's/^xen-//')
XCFG=/boot/xen-$XV.config
KCFG=$(ls /boot/config-* | tail -n 1)
K1=$(ls /boot/vmlinuz-* | sed -e 's,^/boot/vmlinuz-,,' | sort -V | tail -n 1)
K2=$(ls /boot/vmlinuz-* | sed -e 's,^/boot/vmlinuz-,,' | sort -V | head -n 1)
echo "xen=$XV kernels=$K1 $K2"
rm -rf "$F"
layout() {
  d="$F/$1"; shift
  mkdir -p "$d"
  cp -a /boot/grub2 "$d/"
  for x in /boot/xen-*; do cp -a "$x" "$d/"; done
  for v in "$@"; do
    : > "$d/vmlinuz-$v"
    : > "$d/initramfs-$v.img"
    cp "$KCFG" "$d/config-$v"
  done
}
layout five-kernels 7.4.0-0.rc6.1.qubes.1001.fc41.x86_64 7.3.1-1.qubes.30.fc41.x86_64 "$K1" "$K2" 6.6.110-1.qubes.fc41.x86_64
layout two-xen "$K1" "$K2"
cp "$XEN" "$F/two-xen/xen-4.17.5.gz"; cp "$XCFG" "$F/two-xen/xen-4.17.5.config"; ln -s xen-4.17.5.gz "$F/two-xen/xen-4.17.gz"
layout old-kernel "$K1" "$K2"
: > "$F/old-kernel/vmlinuz-$K1.old"; cp "$KCFG" "$F/old-kernel/config-$K1.old"
layout debug-xen "$K1" "$K2"
cp "$XEN" "$F/debug-xen/xen-$XV~debug.gz"; cp "$XCFG" "$F/debug-xen/xen-$XV~debug.config"
layout alias "$K1" "$K2"
[ -e "$F/alias/xen-${XV%.*}.gz" ] || ln -s "xen-$XV.gz" "$F/alias/xen-${XV%.*}.gz"
layout xen-old "$K1" "$K2"
cp "$XEN" "$F/xen-old/xen-$XV.gz.old"
layout no-xen "$K1" "$K2"
rm -f "$F"/no-xen/xen*
for d in $(ls "$F"); do echo "== $d"; ls "$F/$d" | grep -v -E '^grub2$' | tr '\n' ' '; echo; done
df -h /boot | tail -1
