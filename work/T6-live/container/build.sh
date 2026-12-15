#!/bin/bash
# Runs inside localhost/bm-stubdom-fc41 (Fedora 41). /w = bm-stubdom run dir.
# Usage: build-in-container.sh std|full
set -euo pipefail
variant=$1
cd /w
export CFLAGS="$(rpm -E '%{build_cflags}')"
export LDFLAGS="$(rpm -E '%{build_ldflags}')"
echo "CFLAGS=$CFLAGS"
echo "LDFLAGS=$LDFLAGS"
gcc --version | head -1

if [ "$variant" = full ]; then
    QEMU_OPTIONS="--enable-libusb --enable-pa --audio-drv-list=pa"
    QEMU_EXTRA_LDFLAGS="-Wl,-z,nodlopen -Wl,-z,nodump -Wl,-z,noexecstack"
else
    QEMU_OPTIONS="--disable-libusb --audio-drv-list="
    QEMU_EXTRA_LDFLAGS=""
fi

src=/w/src/qemu
bld=/w/build/qemu-$variant
rm -rf "$bld"
mkdir -p "$bld"
cd "$bld"
# Flags copied from qubes-vmm-xen-stubdom-linux Makefile.stubdom (v4.3.4),
# with --disable-werror replaced by --enable-werror.
"$src"/configure \
    --without-default-features \
    --target-list=i386-softmmu \
    --enable-xen \
    --enable-xen-pci-passthrough \
    --enable-werror \
    --disable-sdl \
    --disable-kvm \
    --disable-gtk \
    --disable-slirp \
    --enable-pie \
    --disable-docs \
    --disable-vhost-net \
    --disable-spice \
    --disable-guest-agent \
    --disable-smartcard \
    --disable-vnc \
    --disable-spice \
    --enable-trace-backends=log \
    --disable-gnutls \
    --disable-nettle \
    --disable-gcrypt \
    --disable-vte \
    --disable-curses \
    --disable-cocoa \
    --disable-virtfs \
    --disable-brlapi \
    --disable-curl \
    --disable-rdma \
    --disable-vde \
    --disable-netmap \
    --disable-linux-aio \
    --disable-cap-ng \
    --disable-attr \
    --disable-rbd \
    --disable-libiscsi \
    --disable-libnfs \
    --disable-usb-redir \
    --disable-lzo \
    --disable-snappy \
    --disable-bzip2 \
    --enable-seccomp \
    --disable-coroutine-pool \
    --disable-glusterfs \
    --disable-tpm \
    --disable-libssh \
    --disable-numa \
    --disable-qom-cast-debug \
    --disable-virglrenderer \
    --disable-tools \
    --disable-replication \
    --disable-opengl \
    --disable-virglrenderer \
    --disable-tcg \
    --disable-crypto-afalg \
    --disable-live-block-migration \
    --disable-vhost-user \
    --disable-vhost-crypto \
    --disable-vdi \
    --disable-bochs \
    --disable-cloop \
    --disable-dmg \
    --disable-qcow1 \
    --disable-parallels \
    --disable-vvfat \
    --disable-qed \
    --disable-auth-pam \
    --enable-rng-none \
    $QEMU_OPTIONS \
    --cxx=/non-existent \
    --extra-cflags="-DXEN_PT_LOGGING_ENABLED=1" \
    --extra-ldflags="$QEMU_EXTRA_LDFLAGS" \
    --prefix=/usr
make -j10
cp qemu-system-i386 qemu-system-i386.unstripped
strip --strip-unneeded qemu-system-i386
ls -l qemu-system-i386 qemu-system-i386.unstripped
