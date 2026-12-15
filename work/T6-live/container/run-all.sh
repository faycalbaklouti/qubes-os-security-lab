#!/bin/bash
set -euxo pipefail
cd /w/src/qemu
out=/w/out; mkdir -p $out
setgui() { rm -rf ui/gui-agent; cp -a /w/src/$1 ui/gui-agent; make -C ui/gui-agent/gui-agent-qemu/; }
setgui ga-stock
git status --short | head
bash /w/container/build.sh std
cp /w/build/qemu-std/qemu-system-i386 $out/qemu-stock-rebuilt
cp /w/build/qemu-std/qemu-system-i386.unstripped $out/qemu-stock-rebuilt.unstripped
# variant gui17
cp /w/src/ga-p17/gui-agent-qemu/qubes-gui.c ui/gui-agent/gui-agent-qemu/qubes-gui.c
cp /w/src/ga-p17/gui-common/txrx-vchan.c ui/gui-agent/gui-common/txrx-vchan.c
cd /w/build/qemu-std; make -j10; cp qemu-system-i386 $out/qemu-gui17.unstripped; strip --strip-unneeded -o $out/qemu-gui17 qemu-system-i386
cd /w/src/qemu
cp /w/src/ga-stock/gui-agent-qemu/qubes-gui.c ui/gui-agent/gui-agent-qemu/qubes-gui.c
cp /w/src/ga-stock/gui-common/txrx-vchan.c ui/gui-agent/gui-common/txrx-vchan.c
git apply /w/src/pt5.diff
cd /w/build/qemu-std; make -j10; cp qemu-system-i386 $out/qemu-pt5.unstripped; strip --strip-unneeded -o $out/qemu-pt5 qemu-system-i386
cd /w/src/qemu; git apply -R /w/src/pt5.diff; git status --short | head
sha256sum $out/*
