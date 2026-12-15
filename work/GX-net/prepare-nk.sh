#!/bin/bash
set -euo pipefail
D=/srv/qubes-lab/runs/completion-20261212/GX-kernels
K=/srv/qubes-lab/runs/completion-20261212/GX-misc/knk
L=/srv/qubes-lab/runs/completion-20261212/GX-net
while [ ! -e "$K/stock/KVER" ] || [ ! -e "$K/patched/KVER" ]; do
	sleep 20
done
mkdir -p "$L/packages-nk"
for V in stock patched; do
	KVER=$(cat "$K/$V/KVER")
	S=$D/src
	[ "$V" = stock ] || S=$D/src-patched
	BUILD=$L/build-nk$V
	mkdir -p "$BUILD" "$L/mods/nk$V"
	cp "$L/mods/Makefile" "$L/mods/nb_rx_racer.c" "$L/mods/nf_rx_probe.c" "$L/mods/nf_ctrl_fault.c" "$BUILD/"
	cp "$S/drivers/net/xen-netback/common.h" "$BUILD/common.h"
	make -C "$K/$V/build" M="$BUILD" -j2 modules > "$L/logs-build-modules-nk$V.log" 2>&1
	cp "$BUILD/nb_rx_racer.ko" "$BUILD/nf_rx_probe.ko" "$BUILD/nf_ctrl_fault.ko" "$L/mods/nk$V/"
	tar --transform "s|vmlinuz-$KVER|boot/vmlinuz-$KVER|" \
		-C "$K/$V" "vmlinuz-$KVER" \
		-C "$K/$V/staging" "lib/modules/$KVER" \
		-cf "$L/packages-nk/$KVER.tar"
	sha256sum "$L/packages-nk/$KVER.tar" "$L/mods/nk$V/"*.ko > "$L/packages-nk/$KVER.sha256"
done
date -u > "$L/NK_PREPARED"
