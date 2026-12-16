#!/bin/sh
# usage: collect-dom0-bundle.sh [output dir]
# Run as root in a dom0 with Xen 4.22 tools.  Copies the running kernel, the
# Xen driver modules, xl, xenstored, xenconsoled and xen-init-dom0 with their
# libraries into a bundle for mk-xdom-initramfs.sh.
set -u
O=${1:-/root/xdom-bundle}
rm -rf "$O" "$O.tgz"
mkdir -p "$O/root" "$O/mods"
K=$(uname -r)
echo "kernel $K"
rpm -q xen-hypervisor xen-runtime xen-libs kernel-latest kernel 2>&1 | tr '\n' ' '
echo
cp /boot/vmlinuz-"$K" "$O/vmlinuz"
bins=""
for b in xl xenstored oxenstored xenconsoled xenstore-ls xenstore-read xenstore-write; do
    p=$(command -v "$b" 2>/dev/null) && bins="$bins $p"
done
for b in /usr/lib/xen/bin/xen-init-dom0 /usr/libexec/xen/bin/xen-init-dom0; do
    [ -x "$b" ] && bins="$bins $b"
done
echo "bins:$bins"
for b in $bins; do
    cp -L --parents "$b" "$O/root/"
    ldd "$b" | awk '/=>/ { print $3 } /^[[:space:]]*\// { print $1 }' | while read -r l; do
        [ -f "$l" ] && cp -L --parents "$l" "$O/root/"
    done
done
cp -L --parents /lib64/ld-linux-x86-64.so.2 "$O/root/"
for m in xen-evtchn xen-gntdev xen-gntalloc xen-privcmd xenfs; do
    modprobe --show-depends "$m" 2>&1 | sed "s/^/$m: /"
done >"$O/mods.txt"
awk '$2 == "insmod" { print $3 }' "$O/mods.txt" | awk '!seen[$0]++' | while read -r f; do cp "$f" "$O/mods/"; done
tar czf "$O.tgz" -C "$(dirname "$O")" "$(basename "$O")"
ls -la "$O.tgz"
