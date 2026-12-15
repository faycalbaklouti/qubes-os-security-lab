#!/bin/bash
# usage: build-tree.sh <xen-tree> <log>
# Normal xen.git tools build of tools/xenstored (configure + libs + xenstored), project CFLAGS (-Werror).
set -e
cd "$1"
git log -1 --format="%H %s"
./configure --disable-docs --disable-stubdom --disable-ocamltools --disable-qemu-traditional --disable-rombios --disable-seabios --disable-ipxe --disable-golang --disable-pvshim --with-system-qemu=/usr/bin/false --prefix=/usr >/dev/null
make -j6 -C tools/include >/dev/null
make -j6 -C tools/libs >/dev/null
make -C tools/xenstored clean >/dev/null
make -j6 -C tools/xenstored V=1 2>&1 | grep -E "gcc .*-c .*(core|domain)\.c|warning|error|xenstored$" | sed "s/ -MMD.*-c / ... -c /" | head -8
ls -l tools/xenstored/xenstored
echo BUILD_OK
