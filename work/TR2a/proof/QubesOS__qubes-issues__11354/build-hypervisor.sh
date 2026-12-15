#!/bin/bash
# runs inside fedora:41 container; $1 = src dir name
set -e
cd /w/$1
cp /w/qubes-r43-config xen/.config
make -C xen olddefconfig >/dev/null
export CFLAGS="-O2 -g -Wno-error=address"
make -j8 prefix=/usr xen 2>&1 | tail -3
sha256sum xen/xen xen/xen.gz 2>/dev/null || sha256sum xen/xen
