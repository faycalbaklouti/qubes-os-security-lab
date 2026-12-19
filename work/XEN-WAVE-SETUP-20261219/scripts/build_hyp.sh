#!/bin/bash
# Runs inside the xenwave-build container with the writable tree copy at /b.
# Reproduces the hypervisor part of xen.spec's %build (release build only).
set -e
cd /b
CFLAGS="$(rpm --define '_lto_cflags %{nil}' --eval '%{optflags}')"
LDFLAGS="$(rpm --eval '%{build_ldflags}')"
export LDFLAGS_SAVE=$(echo $LDFLAGS | sed -e 's/-Wl,//g' -e 's/,/ /g' -e 's? -specs=[-a-z/0-9]*??g')
export CFLAGS_SAVE="$CFLAGS"
unset CFLAGS CXXFLAGS FFLAGS LDFLAGS
export LDFLAGS="$LDFLAGS_SAVE"
export CFLAGS="$CFLAGS_SAVE -Wno-error=address"
sed_args=(-e 's/-specs=\/usr\/lib\/rpm\/redhat\/redhat-annobin-cc1//g')
[ "$TREE" = r44 ] && sed_args+=(-e 's/-mtune=[0-9a-z]*//')
export CFLAGS=$(echo $CFLAGS | sed "${sed_args[@]}")
echo "CFLAGS=$CFLAGS"
echo "LDFLAGS=$LDFLAGS"
mkdir -p dist/install/boot/efi/efi/qubes
make -O -j"${JOBS:-24}" V=1 EFI_VENDOR=qubes prefix=/usr xen </dev/null
ls -la xen/xen xen/xen-syms xen/xen.efi dist/install/boot dist/install/boot/efi/efi/qubes
