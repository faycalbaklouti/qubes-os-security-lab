#!/bin/sh
set -u
O=/root/e2e-exp-u56-bundle
rm -rf "$O" /root/e2e-exp-u56-bundle.tgz
mkdir -p "$O/root" "$O/mods"
K=$(uname -r)
echo "kernel $K boot_id $(cat /proc/sys/kernel/random/boot_id)"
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
cat "$O/mods.txt"
awk '$2 == "insmod" { print $3 }' "$O/mods.txt" | awk '!seen[$0]++' >"$O/mods-order.txt"
while read -r f; do cp "$f" "$O/mods/"; done <"$O/mods-order.txt"
grep -i xen /lib/modules/"$K"/modules.builtin >"$O/builtin.txt" || true
du -sh "$O/root" "$O/mods" "$O/vmlinuz"
tar czf /root/e2e-exp-u56-bundle.tgz -C /root e2e-exp-u56-bundle
ls -la /root/e2e-exp-u56-bundle.tgz
echo COLLECT-END
