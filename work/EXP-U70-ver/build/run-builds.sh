#!/bin/bash
set -euo pipefail
L=/srv/qubes-lab/runs/completion-20261212/EXP-U70-ver
sudo -n podman build -q -f "$L/vm/Containerfile.rootfs" -t localhost/exp-u70-ver-rootfs "$L/vm" > "$L/logs/container-rootfs.log" 2>&1 &
PR=$!
sudo -n podman run --rm -v "$L:$L:Z" localhost/exp-u70-ver-kbuild bash "$L/build/kbuild-one.sh" "$L/build/linux-stock" "$L/build/out-stock" 12 > "$L/logs/kbuild-stock.log" 2>&1 &
P1=$!
sudo -n podman run --rm -v "$L:$L:Z" localhost/exp-u70-ver-kbuild bash "$L/build/kbuild-one.sh" "$L/build/linux-fixed" "$L/build/out-fixed" 12 > "$L/logs/kbuild-fixed.log" 2>&1 &
P2=$!
wait $PR
echo "=== ROOTFS CONTAINER OK ==="
wait $P1
echo "=== STOCK KERNEL OK ==="
tail -25 "$L/logs/kbuild-stock.log"
wait $P2
echo "=== FIXED KERNEL OK ==="
tail -25 "$L/logs/kbuild-fixed.log"
echo "=== TESTING drivers/vdpa/vdpa.o COMPILE ==="
sudo -n podman run --rm -v "$L:$L:Z" localhost/exp-u70-ver-kbuild bash "$L/build/vdpa-test.sh" | tee "$L/logs/vdpa-compile.log"
