#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
P=proofs/QubesOS__qubes-core-admin__backup-restore-default-dispvm/README.md
cd /srv/qubes-lab/tracker || exit 1
O=$R/CLOSE-11414/tracker-head
mkdir -p $O/proofs/QubesOS__qubes-core-admin__backup-restore-default-dispvm
git show HEAD:$P > $O/$P
git show HEAD:proofs/README.md > $O/proofs/README.md
git rev-parse HEAD > $O/HEAD.txt
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) now=$(date -u +%FT%TZ)"
echo "HEAD $(cat $O/HEAD.txt) $(git log -1 --format=%cI)"
sha256sum $O/proofs/README.md $O/$P
wc -l $O/proofs/README.md
grep -n "backup-restore-default-dispvm/README.md" $O/proofs/README.md | cut -c1-90
echo "--- last 3 lines of the index"; tail -n 3 $O/proofs/README.md | cut -c1-260
echo "--- the two commits of 18:23 UTC"; git show --stat --format='%h %cI %an | %s' 71b4844 f54a159 | cut -c1-200
echo "--- their index hunks"; git show --format='== %h' 71b4844 f54a159 -- proofs/README.md | cut -c1-700
echo "--- working tree"; git status --short | head -5; echo "(end)"
