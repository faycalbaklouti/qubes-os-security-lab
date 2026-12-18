#!/bin/sh
# usage: checkpage.sh <proof folder name> [norender]
d="$1"
L=/srv/lanes/DOCS-PROOFS-02-A2
T=$L/tracker
f=proofs/$d/README.md
echo "################ $d"
echo "== guard"
python3 $L/checks/guard.py $T $(cat $L/BASE.txt) $f $L/checks/exc/$d.tsv 2>&1 | grep -v '^EXCERPT ok' | tail -40
echo "== render --check"
( cd $T && /srv/lanes/tools/render_md.py $f --repo-root $T --check 2>&1 | tail -12 )
echo "== style-check"
( cd $T && ~/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab $f 2>&1 | grep -E "^(FAIL|WARN|result|  \[)" | grep -v "FAIL model-name" | cut -c1-300 | head -40 )
if [ "$2" != "norender" ]; then
  echo "== render + measure"
  ( cd $T && /srv/lanes/tools/render_md.py $f --repo-root $T --out $L/render-after/$d --tiles none > $L/render-after/$d.log 2>&1; tail -1 $L/render-after/$d.log )
  /srv/lanes/venv-render/bin/python $L/checks/measure_tables.py $L/render-after/$d/page.html 2>&1 | sed "s#$L/render-after/##"
fi
