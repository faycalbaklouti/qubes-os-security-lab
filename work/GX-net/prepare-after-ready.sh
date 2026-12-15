#!/bin/bash
set -euo pipefail
D=/srv/qubes-lab/runs/completion-20261212/GX-kernels
L=/srv/qubes-lab/runs/completion-20261212/GX-net
while [ ! -e "$D/stock/KVER" ] || [ ! -e "$D/patched/KVER" ]; do
	sleep 20
done
mkdir -p "$L/packages"
for V in stock patched; do
	K=$(cat "$D/$V/KVER")
	S=$D/src
	[ "$V" = stock ] || S=$D/src-patched
	BUILD=$L/build-$V
	mkdir -p "$BUILD" "$L/mods/$V"
	cp "$L/mods/Makefile" "$L/mods/nb_rx_racer.c" "$L/mods/nf_rx_probe.c" "$L/mods/nf_ctrl_fault.c" "$BUILD/"
	cp "$S/drivers/net/xen-netback/common.h" "$BUILD/common.h"
	make -C "$D/$V/build" M="$BUILD" -j2 modules > "$L/logs-build-modules-$V.log" 2>&1
	cp "$BUILD/nb_rx_racer.ko" "$BUILD/nf_rx_probe.ko" "$BUILD/nf_ctrl_fault.ko" "$L/mods/$V/"
	tar --transform "s|vmlinuz-$K|boot/vmlinuz-$K|" \
		-C "$D/$V" "vmlinuz-$K" \
		-C "$D/$V/staging" "lib/modules/$K" \
		-cf "$L/packages/$K.tar"
	sha256sum "$L/packages/$K.tar" "$L/mods/$V/"*.ko > "$L/packages/$K.sha256"
done
while [ ! -e "$D/READY" ]; do
	sleep 20
done
cat "$D/READY" > "$L/PREPARED"
date -u >> "$L/PREPARED"
