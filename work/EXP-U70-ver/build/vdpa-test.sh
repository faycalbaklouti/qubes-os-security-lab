#!/bin/bash
set -u
SRC=/srv/qubes-lab/runs/completion-20261212/EXP-U70-ver/build/linux-stock
OUT=/srv/qubes-lab/runs/completion-20261212/EXP-U70-ver/build/out-vdpa
mkdir -p "$OUT"
cp /srv/qubes-lab/runs/completion-20261212/EXP-U70-ver/build/out-stock/.config "$OUT/.config"
cd "$SRC"
scripts/config --file "$OUT/.config" -e VDPA -e VHOST_VDPA
make -s O="$OUT" olddefconfig
make O="$OUT" -j4 drivers/vdpa/vdpa.o 2>&1
echo "VDPA_EXIT=$?"
