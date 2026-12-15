#!/bin/bash
# EXP-U28-ver: independent Sphinx build of qubes-doc main and of main + each EXP-U28 patch (and all six together)
set -u
W=/srv/qubes-lab/runs/completion-20261212/EXP-U28-ver; cd $W
P=/srv/qubes-lab/runs/completion-20261212/EXP-U28/patches
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ) load=$(cut -d' ' -f1-3 /proc/loadavg)"
python3 --version
[ -d venv ] || python3 -m venv venv
. venv/bin/activate
pip -q install -r qubes-doc/requirements.txt 2>&1 | tail -3
pip list 2>/dev/null | grep -i -E "^(sphinx|docutils|sphinx-rtd-theme|sphinx-needs) "
mkdir -p sphinx; cd qubes-doc
BASE=$(git rev-parse origin/main); echo "BASE=$BASE"
ls -a | head -40; ls .github 2>/dev/null; ls _dev 2>/dev/null | head; cat .gitlab-ci.yml 2>/dev/null | head -40
build() { # name
  ( cd ../sphinx/wt-$1 && nice -n 10 sphinx-build -b html -j 6 -q -w ../warn-$1.txt . ../out-$1 > ../build-$1.log 2>&1; echo "$1 build exit $?: $(wc -l < ../warn-$1.txt) warning lines" )
}
git worktree prune
rm -rf ../sphinx/wt-base; git worktree add -q --detach ../sphinx/wt-base $BASE; build base
echo "---- base warnings:"; cat ../sphinx/warn-base.txt | cut -c1-400
for p in $P/*.patch; do
  n=$(basename $p | cut -c1-4)
  rm -rf ../sphinx/wt-$n; git worktree add -q --detach ../sphinx/wt-$n $BASE
  ( cd ../sphinx/wt-$n && git apply --check $p && echo "$n: git apply --check OK on $BASE" && git -c user.name=verifier -c user.email=verifier@invalid am -q $p && git log -1 --format="$n applied as %h %s" && git diff --stat HEAD~1 | tail -1 )
  build $n
done
rm -rf ../sphinx/wt-all; git worktree add -q --detach ../sphinx/wt-all $BASE
( cd ../sphinx/wt-all && for p in $P/*.patch; do git -c user.name=verifier -c user.email=verifier@invalid am -q $p || { echo "ALL: am failed on $p"; git am --abort; break; }; done; git log --oneline $BASE..HEAD | cat )
build all
cd ../sphinx
norm() { sed -E 's/:[0-9]+:/:N:/; s#^.*/wt-[^/]+/##' "$1" | sort -u; }
norm warn-base.txt > n-base.txt
for f in warn-0*.txt warn-all.txt; do r=${f#warn-}; r=${r%.txt}; norm $f > n-$r.txt; echo "== new warnings with $r (vs base): $(comm -13 n-base.txt n-$r.txt | wc -l)"; comm -13 n-base.txt n-$r.txt | cut -c1-400; done
echo "[[SPHINX-END $(date -u +%FT%TZ)]]"
