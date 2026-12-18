#!/bin/sh
d="$1"
L=/srv/lanes/DOCS-PROOFS-08-A2
T=$L/tracker
f=proofs/$d/README.md
echo "################ $d"
echo "== guard"
python3 $L/sib07checks/guard.py $T "$(cat $L/BASE.txt)" $f $L/checks/exceptions/$d.tsv
echo "== models section"
python3 - "$T" "$(cat $L/BASE.txt)" "$f" <<'PY'
import re, subprocess, sys
repo, base, path = sys.argv[1:4]
old = subprocess.run(["git", "-C", repo, "show", "%s:%s" % (base, path)], capture_output=True, text=True, check=True).stdout
new = open("%s/%s" % (repo, path), encoding="utf-8").read()
pat = re.compile(r"<!-- models: .*?<!-- /models: [^>]*-->", re.S)
olds = pat.findall(old)
print("MODELS sections in base: %d, kept byte for byte: %d" % (len(olds), sum(1 for s in olds if s in new)))
PY
echo "== render --check"
( cd $T && /srv/lanes/tools/render_md.py $f --repo-root $T --check 2>&1 | tail -12 )
echo "== style-check (page without the protected models section)"
mkdir -p $L/strip/$d
python3 - "$T/$f" "$L/strip/$d/README.md" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
open(sys.argv[2], "w", encoding="utf-8").write(re.sub(r"\n*<!-- models: .*?<!-- /models: [^>]*-->\n?", "\n", text, flags=re.S))
PY
( cd $T && ~/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab $L/strip/$d/README.md 2>&1 | grep -E "^(FAIL|WARN|result)" | cut -c1-300 )
full=$( cd $T && ~/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab $f 2>&1 | grep -c '^FAIL' )
echo "full page FAIL count, models section included: $full"
if [ "$2" != "norender" ]; then
  echo "== render + measure"
  mkdir -p $L/rt/proofs/$d $L/render-after/$d
  cp $T/$f $L/rt/proofs/$d/README.md
  ( cd $L/rt && /srv/lanes/tools/render_md.py $f --repo-root $L/rt --out $L/render-after/$d --tiles none > $L/render-after/$d/render.log 2>&1; tail -1 $L/render-after/$d/render.log )
  /srv/lanes/venv-render/bin/python $L/sib07checks/measure_tables.py $L/render-after/$d/page.html 2>&1 | tail -2
fi
