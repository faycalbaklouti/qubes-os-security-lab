#!/bin/bash
# Runs inside the xenwave-build tools container with the writable tree copy at /b.
# Reproduces xen.spec's ./configure and tools build flags for the dom0 daemons
# and libraries in scope (libs, xenstored, console, vchan), not the full `make tools`.
set -e
cd /b
export RPM_OPT_FLAGS="$(rpm --define '_lto_cflags %{nil}' --eval '%{optflags}')"
export CFLAGS="$RPM_OPT_FLAGS"
export LDFLAGS="$(rpm --eval '%{build_ldflags}')"
EXTRA_CFLAGS_XEN_TOOLS="$RPM_OPT_FLAGS $LDFLAGS -Wno-error=use-after-free"
export EXTRA_CFLAGS_XEN_TOOLS
export PYTHON=/usr/bin/python3
CONFIG_EXTRA="--with-system-ipxe=/usr/share/ipxe/10ec8139.rom"
if test -f /usr/share/seabios/bios-256k.bin; then
  CONFIG_EXTRA="$CONFIG_EXTRA --with-system-seabios=/usr/share/seabios/bios-256k.bin"
else
  CONFIG_EXTRA="$CONFIG_EXTRA --disable-seabios"
fi
./configure --prefix=/usr --libdir=/usr/lib64 --libexecdir=/usr/libexec \
  --with-system-qemu=/usr/bin/qemu-system-i386 \
  --with-linux-backend-modules="xen-evtchn xen-gntdev xen-gntalloc xen-blkback xen-netback xen-pciback xen-scsiback xen-acpi-processor" \
  --enable-systemd --disable-pygrub $CONFIG_EXTRA
unset CFLAGS CXXFLAGS FFLAGS LDFLAGS
for d in tools/include tools/libs tools/xenstored tools/console tools/vchan; do
  make -O -j"${JOBS:-24}" V=1 OCAML_TOOLS=n prefix=/usr -C "$d" </dev/null
done
ls -la tools/xenstored/xenstored tools/console/daemon/xenconsoled tools/vchan/vchan-socket-proxy \
  tools/libs/light/libxenlight.so.* tools/libs/vchan/libxenvchan.so.*
