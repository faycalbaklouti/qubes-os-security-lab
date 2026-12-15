#!/bin/bash
# MV2-T: reproducible build of one ref with the project's own Dockerfile,
# the same steps as the project's build-with.sh (podman).
# usage: build.sh <name> <repo-dir> <ref> <xen-name>
L=/srv/qubes-lab/runs/MV2-T; N=$1; REPO=$2; REF=$3; X=$4
T=$L/build/$N; rm -rf $T; mkdir -p $T $L/kernels
exec > $L/logs/build-$N.log 2>&1
C=$(git -C $L/src/$REPO rev-parse $REF)
echo "=== $N repo=$REPO ref=$REF commit=$C"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) start=$(date -u +%FT%TZ)"
git -C $L/src/$REPO archive $C | tar -x -C $T
cd $T
echo "--- podman build -t mv2t-$N ."
podman build -t mv2t-$N . 2>&1 | tail -5
echo "image id: $(podman image inspect --format '{{.Id}}' mv2t-$N)"
echo "--- podman run --rm -i -v $T:/tmp/orb-build:Z mv2t-$N"
timeout 5400 nice -n 10 podman run --rm -i --name mv2t-$N -v $T:/tmp/orb-build:Z mv2t-$N < /dev/null
echo "build rc=$?"
echo "SHA2 of build:     $(sha256sum ./dist/$X.xen | cut -d' ' -f1)"
echo "SHA2 current head: $(cut -d' ' -f1 < $X.sha256)"
echo "SHA2 last release: $(cut -d' ' -f1 < $X-release.sha256)"
cp ./dist/$X.xen $L/kernels/$N.xen && sha256sum $L/kernels/$N.xen
cp mirage/*.opam.locked $L/kernels/$N.opam.locked 2>/dev/null
echo "=== done $(date -u +%FT%TZ)"
