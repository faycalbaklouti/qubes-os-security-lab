#!/bin/bash
# usage: build.sh <repo> <commit> <label>
# Fedora 41 (dom0) and Fedora 44 (qube) containers: rpmbuild of the specs the
# way qubes-builderv2 generates them (this runs `make all`), then a plain
# `make all` and the fuzz target with clang, as the repository guide lists.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
img=${IMG:?set IMG to the directory with generate-spec in qb-scripts/}
repo=$1 commit=$2 label=$3
for fv in 41 44; do
  out=$here/out/$label-f$fv; rm -rf "$out"; mkdir -p "$out"
  stage=$here/stage-$label-f$fv; rm -rf "$stage"
  git clone -q --no-local --no-checkout "$repo" "$stage"
  git -C "$stage" checkout -q --detach "$commit"
  spec=rpm_spec/qubes-db-$([ $fv = 41 ] && echo dom0 || echo vm).spec
  if podman run --rm --cpus 4 --memory 4g -v "$stage":/src:ro -v "$out":/out \
      -v $img/qb-scripts:/qb:ro -v "$here/in-container.sh":/ic.sh:ro \
      localhost/rv3qdb-f$fv bash /ic.sh ".fc$fv.$label" rpm_spec/qubes-db.spec $spec \
      > "$out/build.out" 2>&1; then
    echo "BUILD $label f$fv OK"
  else
    echo "BUILD $label f$fv FAIL"; tail -30 "$out/build.out"
  fi
  rm -rf "$stage"
done
