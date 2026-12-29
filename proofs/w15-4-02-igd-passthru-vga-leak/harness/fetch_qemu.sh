#!/bin/bash
# Download QEMU 9.0.2 (release4.3 stubdom) and 11.1.3 (main stubdom), verify the
# upstream signatures against the pubkeys the Qubes repos ship in keys/qemu, and
# extract both into work/qemu-src. Needs about 2 GB of disk until cleaned.
set -eu
W=<workdir>
DL=$W/work/qemu-dl
SRC=$W/work/qemu-src
mkdir -p "$DL" "$SRC"
cd "$DL"
GNUPGHOME=$(mktemp -d)
export GNUPGHOME
cat "$W"/work/qubes-vmm-xen-stubdom-linux/keys/qemu/*.asc | gpg --dearmor > qemu.gpg
for v in 9.0.2 11.1.3; do
    for f in qemu-$v.tar.xz qemu-$v.tar.xz.sig; do
        [ -s "$f" ] || curl -fsSL -o "$f" "https://download.qemu.org/$f"
    done
    gpgv --keyring ./qemu.gpg qemu-$v.tar.xz.sig qemu-$v.tar.xz
    sha256sum qemu-$v.tar.xz
    if [ ! -d "$SRC/qemu-$v" ]; then
        mkdir -p "$SRC/qemu-$v"
        tar -C "$SRC/qemu-$v" --strip-components=1 -xf qemu-$v.tar.xz
    fi
done
echo FETCH_DONE
