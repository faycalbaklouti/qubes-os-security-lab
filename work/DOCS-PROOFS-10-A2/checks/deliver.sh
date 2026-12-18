#!/bin/bash
set -eu
L=/srv/lanes/DOCS-PROOFS-10-A2
R=/srv/qubes-lab/runs/completion-20261212/DOCS-PROOFS-10-A2
rm -rf "$L/out" && mkdir -p "$L/out/renders" "$L/out/checks" "$L/out/council"
for d in "$L"/render-full/after/*/; do
  n=$(basename "$d")
  cp "$L/render-full/before/$n/desktop-light.png" "$L/out/renders/$n--before-desktop-light.png"
  cp "$d/desktop-light.png" "$L/out/renders/$n--after-desktop-light.png"
  cp "$d/phone-light.png" "$L/out/renders/$n--after-phone-light.png"
done
cp "$L/docs.patch" "$L/BASE.txt" "$L/FILES.txt" "$L/SUMMARY.md" "$L/PLAN.md" "$L/CONTEXT.md" "$L/NOTES.md" "$L/out/"
cp "$L"/checks/*.py "$L"/checks/*.sh "$L"/checks/*.json "$L/out/checks/"
cp "$L"/checks/before-*.txt "$L"/checks/after-*.txt "$L"/checks/quick-style.txt "$L"/checks/style-table.md "$L/out/checks/"
for r in 1 2 3; do
  [ -f "/srv/lanes/council/DOCS-PROOFS-10-A2/round-$r/RESPONSES.md" ] && cp "/srv/lanes/council/DOCS-PROOFS-10-A2/round-$r/RESPONSES.md" "$L/out/council/RESPONSES-round-$r.md"
done
ssh -o BatchMode=yes aws "mkdir -p $R"
scp -q -r "$L"/out/* "aws:$R/"
for r in 1 2 3; do
  [ -f "$L/out/council/RESPONSES-round-$r.md" ] && scp -q "$L/out/council/RESPONSES-round-$r.md" "aws:/srv/qubes-lab/runs/completion-20261212/COUNCIL/DOCS-PROOFS-10-A2/round-$r/RESPONSES.md"
done
ssh -o BatchMode=yes aws "cd $R && ls && ls renders | wc -l && sha256sum docs.patch"
sha256sum "$L/docs.patch"
