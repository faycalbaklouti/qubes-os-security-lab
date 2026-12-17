#!/bin/bash
set -euo pipefail
L=$LAB
LOG=${LOG:-$L/notes/kbuild-tip.log}
OUT=${OUT:-$L/build/out-tip}
JOBS=${JOBS:-20}
exec >"$LOG" 2>&1
echo "container kbuild start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
if ! sudo -n podman image exists localhost/test-kbuild; then
  sudo -n podman build -q -t localhost/test-kbuild -f $L/notes/Containerfile.kbuild $L/notes
fi
sudo -n rm -rf "$OUT"
mkdir -p "$OUT"
sudo -n podman run --rm --name test-kbuild -v "$L:$L:Z" -e OUT="$OUT" -e JOBS="$JOBS" \
  localhost/test-kbuild bash "$L/notes/kbuild.sh"
rc=$?
sudo -n chown -R "$(id -u):$(id -g)" "$OUT"
echo "container rc=$rc"
