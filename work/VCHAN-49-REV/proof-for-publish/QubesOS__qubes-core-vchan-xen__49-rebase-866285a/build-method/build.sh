#!/bin/bash
# usage: build.sh <name> <git-ref> <41|44> <dist>
set -euo pipefail
B=/srv/e2e-pr49/build
W=/srv/e2e-pr49/work/vchan
name=$1 ref=$2 fv=$3 dist=$4
out=$B/out/$name-f$fv; rm -rf "$out"; mkdir -p "$out"
stage=$B/stage/$name-f$fv; rm -rf "$stage"; mkdir -p "$B/stage"
git clone -q --no-checkout "$W" "$stage"
git -C "$stage" checkout -q --detach "$(git -C "$W" rev-parse "$ref")"
if podman run --rm --cpus 4 --memory 6g -v "$stage:/src:ro" -v "$out:/out" -v "$B/img/qb-scripts:/qb:ro" \
     -v "$B/in-container.sh:/ic.sh:ro" "localhost/v49-f$fv" bash /ic.sh "$dist" rpm_spec/libvchan.spec \
     > "$out/build.out" 2>&1; then
  echo "BUILD $name f$fv OK"
else
  echo "BUILD $name f$fv FAIL"; tail -30 "$out/build.out"
fi
rm -rf "$stage"
