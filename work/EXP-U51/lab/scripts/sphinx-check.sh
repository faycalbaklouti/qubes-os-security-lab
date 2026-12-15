#!/bin/bash
# EXP-U51: build qubes-doc at the base commit and at each u51-* branch; report warnings that are new on a branch (adapted from EXP-U28's sphinx-check.sh)
set -u
W=/srv/lanes/EXP-U51; cd $W
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
[ -d tmp/venv ] || python3 -m venv tmp/venv
. tmp/venv/bin/activate; pip -q install -r qubes-doc/requirements.txt 2>&1 | tail -2; pip -q list 2>/dev/null | grep -i -E "^sphinx "
mkdir -p tmp/sphinx; cd qubes-doc
for ref in base $(git for-each-ref --format='%(refname:short)' refs/heads/ | grep '^u51-'); do
  rm -rf ../tmp/sphinx/wt-$ref; git worktree prune
  if [ $ref = base ]; then git worktree add -q --detach ../tmp/sphinx/wt-$ref 43dfee9c459220c6460312505deecd9e7cc1e681; else git worktree add -q --detach ../tmp/sphinx/wt-$ref $ref; fi
  (cd ../tmp/sphinx/wt-$ref && nice -n 19 sphinx-build -b html -j 4 -q -w ../warn-$ref.txt . ../out-$ref > ../log-$ref.txt 2>&1; echo "$ref build exit $?: $(wc -l < ../warn-$ref.txt) warning lines")
done
cd ../tmp/sphinx
norm() { sed -E 's/:[0-9]+:/:N:/; s#^.*/wt-[^/]+/##' "$1" | sort -u; }
norm warn-base.txt > n-base.txt
for f in warn-u51-*.txt; do r=${f#warn-}; r=${r%.txt}; norm $f > n-$r.txt; echo "== new warnings on $r:"; comm -13 n-base.txt n-$r.txt; done
for p in user/advanced-topics/gui-domain user/how-to-guides/how-to-use-usb-devices user/templates/templates; do ls -l out-*/$p.html 2>/dev/null | awk '{print $5, $9}'; done
for d in wt-*; do git -C $W/qubes-doc worktree remove --force $d 2>/dev/null; done
rm -rf out-*
echo "[[SPHINX-END]]"
