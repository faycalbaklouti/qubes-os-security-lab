#!/bin/sh
# usage: mk-xdom-initramfs.sh <dom0 bundle dir> <XTF tests dir>
# The bundle is the output of collect-dom0-bundle.sh; the tests dir holds the
# built pv-pf-spin and pv-ldt-return-xdom tests.  Needs a static busybox.
set -eu
D=${D:-$(pwd)}
B=$1 X=$2
I=$D/xdom/initramfs
rm -rf "$I"
mkdir -p "$I/bin" "$I/sbin" "$I/proc" "$I/sys" "$I/dev" "$I/run" "$I/etc/xen" "$I/tests" "$I/lib/xenmods" "$I/var"
cp "${BUSYBOX:-/bin/busybox}" "$I/bin/busybox"
cp -a "$B/root/." "$I/"
ln -s ../lib64 "$I/usr/lib64"
for m in xen-evtchn xen-gntdev xen-gntalloc xen-privcmd xenfs; do cp "$B/mods/$m.ko" "$I/lib/xenmods/"; done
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
cp "$D/scripts/xdom-init" "$I/init"
chmod 755 "$I/init"
(cd "$I" && find . | cpio -o -H newc --quiet | gzip -9) >"$D/xdom/initramfs.cpio.gz"
cp "$B/vmlinuz" "$D/xdom/vmlinuz"
sha256sum "$D/xdom/initramfs.cpio.gz" "$D/xdom/vmlinuz"
