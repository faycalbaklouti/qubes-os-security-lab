#!/bin/sh
set -eu
T=/srv/lanes/EXP-U56/tmp/xdom
B=$T/e2e-exp-u56-bundle
X=/srv/lanes/EXP-U56/src/xtf/tests
I=$T/initramfs
rm -rf "$I"
mkdir -p "$I/bin" "$I/sbin" "$I/proc" "$I/sys" "$I/dev" "$I/run" "$I/etc/xen" "$I/tests" "$I/lib/xenmods" "$I/var"
cp /bin/busybox "$I/bin/busybox"
cp -a "$B/root/." "$I/"
ln -s ../lib64 "$I/usr/lib64"
for m in xen-evtchn xen-gntdev xen-gntalloc xen-privcmd; do cp "$B/mods/$m.ko" "$I/lib/xenmods/"; done
cp "$B/mods/xenfs.ko" "$I/lib/xenmods/"
cp "$X/pv-pf-spin/test-pv64-pv-pf-spin" "$X/pv-ldt-return-xdom/test-pv64-pv-ldt-return-xdom" "$I/tests/"
cat >"$I/etc/xen/spin.cfg" <<EOF
name = "spin"
type = "pv"
kernel = "/tests/test-pv64-pv-pf-spin"
memory = 32
vcpus = 1
cpus = "0"
EOF
cat >"$I/etc/xen/recv.cfg" <<EOF
name = "recv"
type = "pv"
kernel = "/tests/test-pv64-pv-ldt-return-xdom"
memory = 32
vcpus = 1
cpus = "0"
EOF
cp /srv/lanes/EXP-U56/scripts/xdom-init "$I/init"
chmod 755 "$I/init"
(cd "$I" && find . | cpio -o -H newc --quiet | gzip -9) >"$T/xdom-initramfs.cpio.gz"
cp "$B/vmlinuz" "$T/vmlinuz-r44"
ls -la "$T/xdom-initramfs.cpio.gz" "$T/vmlinuz-r44"
sha256sum "$T/xdom-initramfs.cpio.gz" "$T/vmlinuz-r44"
echo MK-END
