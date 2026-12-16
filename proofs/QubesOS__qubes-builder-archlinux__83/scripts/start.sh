#!/bin/bash
# Usage: start.sh <arm>...   (arms: stock fix final reverted reuse; RPMs for stock, fix and final only)
set -eu
D="${D:-$PWD}"
cd "$D"
sudo podman build -q -t localhost/pr83-builder:latest -f Containerfile . >/dev/null
TS=$(date -u +%Y%m%d%H%M)
for arm in "$@"; do
    sudo rm -rf "arms/$arm"
    mkdir -p "arms/$arm/builder" "arms/$arm/out"
    sudo podman rm -f "pr83-$arm" >/dev/null 2>&1 || true
    sudo podman run -d --name "pr83-$arm" --privileged --network host \
        -e TEMPLATE_TIMESTAMP="$TS" -e NO_RPM="$(case $arm in stock|fix|final) echo 0;; *) echo 1;; esac)" \
        -v "$D/src:/src:ro" -v "$D/run-arm.sh:/run-arm.sh:ro" \
        -v "$D/arms/$arm/builder:/builder" -v "$D/arms/$arm/out:/out" \
        localhost/pr83-builder:latest bash /run-arm.sh "$arm" "archlinux-pr83-$arm"
done
sudo podman ps --filter name=pr83- --format '{{.Names}} {{.Status}}'
