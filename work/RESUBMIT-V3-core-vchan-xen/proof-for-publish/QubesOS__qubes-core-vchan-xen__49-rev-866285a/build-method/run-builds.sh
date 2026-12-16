#!/bin/bash
# Build the arms as RPMs for dom0 (fc41) and the templates (fc44).
# base = main 866285a, pr = the branch, rev = the branch plus git revert,
# prrfc = the branch built against kernel-headers carrying the RFC ioctl (fc44 only).
set -u
WORK=${WORK:?set WORK to a scratch directory}
B=$WORK/build
SRC=$WORK/qubes-core-vchan-xen
cd "$B/img"
for fv in 41 44; do
  podman build -q -t "localhost/rv3v49-f$fv" -f "Containerfile.f$fv" . > "$B/img-f$fv.log" 2>&1 \
    && echo "IMAGE rv3v49-f$fv OK" || { echo "IMAGE rv3v49-f$fv FAIL"; tail -20 "$B/img-f$fv.log"; exit 1; }
done
one() {
  local name=$1 ref=$2 fv=$3 dist=$4 rfc=${5:-}
  local out=$B/out/$name-f$fv stage=$B/stage/$name-f$fv
  rm -rf "$out" "$stage"; mkdir -p "$out" "$B/stage"
  git clone -q --no-checkout "$SRC" "$stage"
  git -C "$stage" checkout -q --detach "$(git -C "$SRC" rev-parse "$ref")"
  if podman run --rm --cpus 3 --memory 4g -v "$stage:/src:ro" -v "$out:/out" -v "$B/img/qb-scripts:/qb:ro" \
       -v "$B/in-container.sh:/ic.sh:ro" "localhost/rv3v49-f$fv" bash /ic.sh "$dist" rpm_spec/libvchan.spec $rfc \
       > "$out/build.out" 2>&1; then
    echo "BUILD $name f$fv OK"
  else
    echo "BUILD $name f$fv FAIL"; tail -30 "$out/build.out"
  fi
  rm -rf "$stage"
}
for fv in 41 44; do
  one base origin/main "$fv" ".fc$fv.rv3base" &
  one pr rv3-pr "$fv" ".fc$fv.rv3pr" &
  one rev rv3-rev "$fv" ".fc$fv.rv3rev" &
  wait
done
one prrfc rv3-pr 44 ".fc44.rv3prrfc" rfc
echo ALL_BUILDS_DONE
