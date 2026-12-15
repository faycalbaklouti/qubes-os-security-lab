#!/bin/sh
# usage: checkpage.sh <proof folder name> [norender]
d="$1"
L=/srv/lanes/DOCS-PROOFS-07
T=$L/tracker
f=proofs/$d/README.md
echo "################ $d"
echo "== guard"
python3 $L/notes/guard.py $T $(cat /srv/lanes/DOCS-PROOFS-07/notes/BASE.txt) $f $L/notes/exceptions/$d.tsv
echo "== render --check"
( cd $T && /srv/lanes/tools/render_md.py $f --repo-root $T --check 2>&1 | tail -12 )
echo "== style-check"
( cd $T && ~/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab $f 2>&1 | grep -E "^(FAIL|WARN|result)" | cut -c1-260 )
if [ "$2" != "norender" ]; then
  echo "== render + measure"
  mkdir -p $L/rt/proofs/$d $L/render-after/$d
  cp $T/$f $L/rt/proofs/$d/README.md
  ( cd $L/rt && /srv/lanes/tools/render_md.py $f --repo-root $L/rt --out $L/render-after/$d --tiles none > $L/render-after/$d/render.log 2>&1; tail -1 $L/render-after/$d/render.log )
  $L/notes/measure_tables.py $L/render-after/$d/page.html 2>&1 | tail -2
  python3 - <<PY
import json
m=json.load(open("$L/render-after/$d/manifest.json"))
print("heights:", {s["file"]: s["page_height"] for s in m["shots"]})
PY
fi
