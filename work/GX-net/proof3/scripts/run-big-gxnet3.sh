#!/bin/bash
set -u
L=/root/e2e/GX-net
cd "$L"
while ! grep -q "ALL DONE" run-all-gxnet3.out; do sleep 10; done
for V in stock patched; do
	echo "[$(date -u +%T)] boot $V for netbackbig"
	bash "$L/boot-variant.sh" "$V" > "$L/boot-netbackbig-$V.log" 2>&1 || { echo "boot failed $V"; continue; }
	bash "$L/gx-net2.sh" netbackbig "$V" "netbackbig-$V" > /dev/null 2>&1
	echo "[$(date -u +%T)] netbackbig-$V rc=$?"
done
echo "[$(date -u +%T)] BIG DONE"
