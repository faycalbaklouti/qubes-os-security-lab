#!/bin/bash
# EXP-U39-ver: build the nested-lab inputs on aws4.
#  - debug hypervisor from Xen 4.19.6 + Qubes release4.3 9a0e6ec (4.19.6-7) with the
#    Qubes .config plus the spec's debug options (CONFIG_DEBUG, FRAME_POINTER, TRACEBUFFER)
#  - release hypervisor from the same tree and config (to compare with the shipped binary)
#  - Xen 4.19.6 toolstack with in-tree qemu-xen for the Ubuntu nested dom0
set -euo pipefail
B=/srv/qubes-lab/runs/exp-u39-ver
S=$B/src
mkdir -p "$S" "$B/builds" "$B/logs"
cd "$S"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) start=$(date -u +%FT%TZ)"
[ -f xen-4.19.6.tar.gz ] || curl -sSfL -o xen-4.19.6.tar.gz https://downloads.xenproject.org/release/xen/4.19.6/xen-4.19.6.tar.gz
echo "c95ead2c654b848b684b0d9d66bfb244eaa57733a8b180510d42ad7680f116a9  xen-4.19.6.tar.gz" | sha256sum -c -
rm -rf tree && mkdir tree && tar -xzf xen-4.19.6.tar.gz -C tree --strip-components=1
grep -E '^Patch[0-9]+:' "$S/qvx/xen.spec.in" | sort -t: -k1.6n | awk '{print $2}' > "$S/series.txt"
echo "patches in series: $(wc -l < "$S/series.txt")"
grep -l 'INTERFACE_VERSION' $(sed "s#^#$S/qvx/#" "$S/series.txt") 2>/dev/null && echo "WARNING: a Qubes patch touches an interface version" || echo "no Qubes patch touches an interface version"
cd tree
n=0
while read -r p; do
  patch -p1 -s --no-backup-if-mismatch < "$S/qvx/$p"
  n=$((n+1))
done < "$S/series.txt"
echo "applied $n Qubes patches"
cd "$S"

build_hv() {
  local tag="$1" dbg="$2"
  rm -rf "hv-$tag" && cp -a tree "hv-$tag"
  cp "$S/qvx/config" "hv-$tag/xen/.config"
  if [ "$dbg" = y ]; then
    printf 'CONFIG_DEBUG=y\nCONFIG_FRAME_POINTER=y\nCONFIG_TRACEBUFFER=y\n' >> "hv-$tag/xen/.config"
  fi
  make -C "hv-$tag/xen" olddefconfig > "$B/logs/hv-$tag-build.log" 2>&1
  make -C "hv-$tag/xen" -j12 >> "$B/logs/hv-$tag-build.log" 2>&1
  mkdir -p "$B/builds/$tag"
  cp "hv-$tag/xen/xen.gz" "hv-$tag/xen/xen-syms" "$B/builds/$tag/"
  cp "hv-$tag/xen/.config" "$B/builds/$tag/config"
  echo "built $tag: $(sha256sum "$B/builds/$tag/xen.gz" | cut -c1-16) $(grep -E '^CONFIG_DEBUG=|^# CONFIG_DEBUG ' "$B/builds/$tag/config")"
}
build_hv stock-dbg y &
build_hv src-rel n &
wait
echo "hypervisor builds done $(date -u +%FT%TZ)"

# Toolstack from the unpatched 4.19.6 tarball (tools only need the 4.19 interface versions).
rm -rf tools-tree && mkdir tools-tree && tar -xzf xen-4.19.6.tar.gz -C tools-tree --strip-components=1
cd tools-tree
./configure --prefix=/usr --libdir=/usr/lib --sysconfdir=/etc --localstatedir=/var \
  --disable-stubdom --disable-docs --enable-systemd --disable-ocamltools \
  --with-system-seabios=/usr/share/seabios/bios-256k.bin \
  --disable-ipxe --disable-rombios --disable-golang --disable-qemu-traditional \
  > "$B/logs/tools-configure.log" 2>&1
make -j20 dist-tools > "$B/logs/tools-build.log" 2>&1
tar -C dist/install -czf "$B/builds/dist-419.tar.gz" usr etc
echo "tools done $(date -u +%FT%TZ) $(ls -la "$B/builds/dist-419.tar.gz")"
echo BUILD_ALL_DONE
