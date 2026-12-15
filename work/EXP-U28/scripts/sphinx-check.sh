#!/bin/bash
# EXP-U28: build qubes-doc at the base commit and at each u28-* branch; report warnings that are new on a branch
set -u
W=/srv/qubes-lab/runs/EXP-U28; cd $W
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
[ -d venv ] || python3 -m venv venv
. venv/bin/activate; pip -q install -r qubes-doc/requirements.txt 2>&1 | tail -2; pip -q list 2>/dev/null | grep -i -E "^sphinx " 
mkdir -p sphinx; cd qubes-doc
for ref in base $(git for-each-ref --format='%(refname:short)' refs/heads/ | grep '^u28-'); do
  rm -rf ../sphinx/wt-$ref; if [ $ref = base ]; then git worktree add -q --detach ../sphinx/wt-$ref 43dfee9c459220c6460312505deecd9e7cc1e681; else git worktree add -q --detach ../sphinx/wt-$ref $ref; fi
  (cd ../sphinx/wt-$ref && nice -n 19 sphinx-build -b html -j 8 -q -w ../warn-$ref.txt . ../out-$ref > /dev/null 2>&1; echo "$ref build exit $?: $(wc -l < ../warn-$ref.txt) warning lines")
done
cd ../sphinx
norm() { sed -E 's/:[0-9]+:/:N:/; s#^.*/wt-[^/]+/##' "$1" | sort -u; }
norm warn-base.txt > n-base.txt
for f in warn-u28-*.txt; do r=${f#warn-}; r=${r%.txt}; norm $f > n-$r.txt; echo "== new warnings on $r:"; comm -13 n-base.txt n-$r.txt; done
for d in wt-*; do git -C ../qubes-doc worktree remove --force $d 2>/dev/null; done
rm -rf out-*
echo "[[SPHINX-END]]"
