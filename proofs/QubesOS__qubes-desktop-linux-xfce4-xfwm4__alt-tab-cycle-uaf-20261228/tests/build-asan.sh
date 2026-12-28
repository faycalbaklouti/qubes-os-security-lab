#!/bin/bash
# Build xfwm4 with ASan and UBSan from a tarball plus the Qubes patch series.
#
# Usage (inside the build container, /work is the lane directory):
#   build-asan.sh <name> <tarball> <patch dir> <patch>...
#   (a patch argument with a slash is used as given, not looked up in the patch dir)
#
# The tree is /work/build/<name>-src, the build is /work/build/<name>, the
# result is /work/build/<name>/src/xfwm4.
set -eu

NAME="$1"
TARBALL="$2"
PATCHDIR="$3"
shift 3

SRC="/work/build/${NAME}-src"
BLD="/work/build/${NAME}"

rm -rf "$SRC" "$BLD"
mkdir -p "$SRC" "$BLD"
tar --no-same-owner --strip-components=1 -xf "$TARBALL" -C "$SRC"
for p in "$@"; do
    case "$p" in
        */*) file="$p" ;;
        *) file="$PATCHDIR/$p" ;;
    esac
    patch -d "$SRC" -p1 -s --fuzz=0 --no-backup-if-mismatch < "$file"
done

cd "$BLD"
CFLAGS="-O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer -DSHOW_POSITION" \
LDFLAGS="-fsanitize=address,undefined" \
    "$SRC/configure" --prefix=/usr --libdir=/usr/lib64 --disable-static \
    > "/work/build/${NAME}-configure.log" 2>&1
make -j"$(nproc)" > "/work/build/${NAME}-make.log" 2>&1
ls -l "$BLD/src/xfwm4"
