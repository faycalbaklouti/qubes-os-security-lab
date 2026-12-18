#!/bin/sh
set -u
LD=/srv/qubes-lab/runs/completion-20261212/GOAL-AUDIT-20261218/scratch/b3
mkdir -p $LD
cd /srv/qubes-lab/tracker
REF=$(git rev-parse origin/main)
echo "$REF" > $LD/ref.txt
git show $REF:ops/tools/public_scan.py > $LD/public_scan.py
: > $LD/status.txt
for e in $(git ls-tree --name-only $REF); do
  t=$(git cat-file -t $REF:$e)
  p=$e; [ "$t" = tree ] && p=$e/
  f=$LD/hits-$(echo $e | tr '/.' '__').txt
  python3 $LD/public_scan.py --repo /srv/qubes-lab/tracker --ref $REF --path $p > $f 2> $f.err
  rc=$?
  echo "$p rc=$rc lines=$(grep -c . $f) $(tail -1 $f | cut -c1-120)" >> $LD/status.txt
done
echo SCANDONE >> $LD/status.txt
