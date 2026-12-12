#!/bin/bash
# usage: build.sh <name> <worktree> <41|44> <dist-suffix> <spec...>
set -euo pipefail
B=/srv/qubes-lab/runs/completion-20261212/L3-e2e-ipc/build
name=$1 wt=$2 fv=$3 dist=$4; shift 4
out=$B/out/$name-f$fv; rm -rf $out; mkdir -p $out
stage=$B/stage/$name-f$fv; rm -rf $stage; mkdir -p $B/stage
git clone -q --no-local --no-checkout $wt $stage && git -C $stage checkout -q --detach $(git -C $wt rev-parse HEAD)
podman run --rm --cpus 6 --memory 8g -v $stage:/src:ro -v $out:/out -v $B/img/qb-scripts:/qb:ro -v $B/in-container.sh:/ic.sh:ro localhost/l3-f$fv bash /ic.sh "$dist" "$@" > $out/build.out 2>&1 && echo "$name f$fv OK" || { echo "$name f$fv FAIL"; tail -30 $out/build.out; }
rm -rf $stage
