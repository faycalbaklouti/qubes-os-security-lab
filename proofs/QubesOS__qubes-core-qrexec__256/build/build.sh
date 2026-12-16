#!/bin/bash
# usage: build.sh <name> <git-rev> <41|44> <dist> <spec>...
set -euo pipefail
L=/srv/lanes/RESUBMIT-V3-core-qrexec
name=$1 rev=$2 fv=$3 dist=$4; shift 4
out=/var/tmp/rv3qr1-build/out/$name; src=/var/tmp/rv3qr1-build/src/$name
rm -rf "$out" "$src"; mkdir -p "$out" "$src"
git clone -q --no-local --no-checkout $L/repo "$src" && git -C "$src" checkout -q --detach "$(git -C $L/repo rev-parse "$rev")"
podman run --rm --cpus 4 --memory 6g -v "$src":/src:ro,Z -v "$out":/out:Z -v $L/build/in-container.sh:/ic.sh:ro,Z localhost/rv3qr1-build-f$fv bash /ic.sh "$dist" "$@" > "$out/build.out" 2>&1 && echo "$name OK $(ls $out/rpms | tr '\n' ' ')" || { echo "$name FAIL"; tail -30 "$out/build.out"; }
