#!/bin/sh
L=/srv/lanes/DOCS-PROOFS-06-A2
render_one() {
  side="$1"; d="$2"
  if [ "$side" = after ]; then cp "$L/tracker/proofs/$d/README.md" "$L/rt-after/proofs/$d/README.md"; fi
  ( cd "$L/rt-$side" && /srv/lanes/tools/render_md.py "proofs/$d/README.md" --repo-root "$L/rt-$side" --out "$L/render/$side/$d" --tiles none > "$L/render/$side-$d.log" 2>&1 ) || echo "RENDER-FAIL $side $d"
}
mkdir -p $L/render/before $L/render/after
for side in ${SIDES:-before after}; do
  for d in $(cat $L/dirs.txt); do
    render_one $side $d &
    while [ "$(jobs -p | wc -l)" -ge 4 ]; do sleep 1; done
  done
done
wait
echo RENDER-DONE
