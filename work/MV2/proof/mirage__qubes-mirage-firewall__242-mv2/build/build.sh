#!/bin/bash
# usage: build.sh <name> <repo> <commit> <image> [mq-commit]
L=/srv/qubes-lab/runs/MV2; N=$1; R=$2; C=$3; IMG=$4; MQ=$5
T=$L/build/$N; rm -rf $T; mkdir -p $T $L/kernels
exec > $L/logs/build-$N.log 2>&1
echo "=== $N repo=$R commit=$C image=$(podman image inspect --format '{{.Id}}' $IMG) mq=$MQ start $(date -u +%FT%TZ)"
if [ "$R" = peer ]; then cp $L/peer-src/* $T/; else git -C $L/src/$R archive $C | tar -x -C $T; fi
CMDL=$(podman image inspect --format '{{json .Config.Cmd}}' $IMG | python3 -c 'import json,sys;c=json.load(sys.stdin);print(c[-1])')
if [ -n "$MQ" ]; then
  INNER="opam exec -- sh -exc 'opam pin add -yn mirage-qubes.2.1.0 git+file:///mq#$MQ && opam pin add -yn mirage-qubes-ipv4.2.1.0 git+file:///mq#$MQ' && $CMDL"
  timeout 5400 podman run --rm --name mv2-$N -v $T:/tmp/orb-build -v $L/src/mirage-qubes:/mq:ro $IMG sh -c "$INNER"
else
  timeout 5400 podman run --rm --name mv2-$N -v $T:/tmp/orb-build $IMG
fi
echo "build rc=$?"
for f in $T/dist/*.xen; do b=$(basename $f .xen); cp $f $L/kernels/$N.xen; done
cp $T/mirage/*.opam.locked $L/kernels/$N.opam.locked 2>/dev/null
sha256sum $L/kernels/$N.xen
echo "=== done $(date -u +%FT%TZ)"
