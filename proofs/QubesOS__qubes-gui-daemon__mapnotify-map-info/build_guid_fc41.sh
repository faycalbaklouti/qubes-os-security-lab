#!/bin/sh
# Build qubes-guid (pre-fix main and the fix) for Fedora 41 dom0, inside a
# fedora:41 container, with the project's Makefile.
# usage: build_guid_fc41.sh <lane dir>
set -eu
L=$1
S=/srv/qubes-lab/runs/wave2-userspace-c/work/sysroot-fc41
podman run --rm -v "$L/src:/src:Z" -v "$S:/sysroot:ro,Z" -v "$L/kits/i-6/build:/out:Z" \
    registry.fedoraproject.org/fedora:41 sh -c '
set -e
dnf -q -y install gcc make pkgconf-pkg-config libX11-devel libxcb-devel xcb-util-devel \
    libpng-devel libnotify-devel libconfig-devel glib2-devel xen-devel git-core >/dev/null 2>&1
gcc --version | head -1
rpm -q xen-libs
for t in gd-main qubes-gui-daemon; do
    rm -rf /tmp/b && cp -a /src/$t /tmp/b
    cd /tmp/b/gui-daemon && rm -f *.o ../gui-common/*.o qubes-guid
    PKG_CONFIG_PATH=/sysroot/usr/lib64/pkgconfig make -s BACKEND_VMM=xen \
        CFLAGS="-I/src/qubes-gui-common/include -I/sysroot/usr/include -I/sysroot/usr/include/vchan-xen" \
        LDFLAGS="-L/sysroot/usr/lib64 -lvchan-xen" qubes-guid 2>&1 | grep -v -e vchan -e PKG_CONFIG || true
    out=/out/qubes-guid.$( [ $t = gd-main ] && echo main || echo fix )
    cp qubes-guid $out
    echo "$t -> $out sha256 $(sha256sum < $out | cut -c1-16)"
done
'
