#!/bin/bash
# GX-net3 run order: each case starts from freshly booted qubes.
set -u
L=/root/e2e/GX-net
cd "$L"
run() {
	V=$1 C=$2 LBL=$3
	echo "[$(date -u +%T)] boot $V for $C ($LBL)"
	bash "$L/boot-variant.sh" "$V" > "$L/boot-$LBL.log" 2>&1 || { echo "boot failed $LBL"; return 1; }
	bash "$L/gx-net.sh" "$C" "$V" "$LBL" > /dev/null 2>&1
	echo "[$(date -u +%T)] $LBL rc=$?"
}
run stock netback netback-stock-3
run patched regression regression-patched
run patched netfront netfront-patched
run patched netback netback-patched
echo "[$(date -u +%T)] ALL DONE"
