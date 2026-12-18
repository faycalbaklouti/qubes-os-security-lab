#!/bin/sh
d="$1"
L=/srv/lanes/DOCS-PROOFS-06-A2
T=$L/tracker
f=proofs/$d/README.md
echo "################ $d"
echo "== guard"
python3 $L/checks/guard.py $T 212b00a9b7f92e8318056a93d8ac465cf53980f2 $f $L/checks/exceptions/$d.tsv
echo "== models + shape"
python3 $L/checks/models_check.py $T 212b00a9b7f92e8318056a93d8ac465cf53980f2 $f
echo "== render --check"
( cd $T && /srv/lanes/tools/render_md.py $f --repo-root $T --check 2>&1 | tail -12 )
echo "== style-check"
( cd $T && python3 $L/checks/style_filter.py $f ~/.omo/agent/skills/qubes-description-quality/tools/style-check )
