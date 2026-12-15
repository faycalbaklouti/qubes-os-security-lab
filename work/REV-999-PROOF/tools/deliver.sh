#!/bin/bash
# Write the rewritten proof files in place on the lab host. Refuses if the folder there changed since it was copied.
# usage: deliver.sh   (on the lane host)
set -eu
L=/srv/lanes/REV-999-PROOF; P=QubesOS__qubes-core-admin__999; D=/srv/qubes-lab/runs/completion-20261212/REV-999-DEDUP/proof-for-publish/QubesOS__qubes-core-admin__999
cd $L
(cd orig/$P && find . -type f | LC_ALL=C sort | xargs sha256sum) > snap/orig-all.sha256
ssh aws "cd $D && find . -type f | LC_ALL=C sort | xargs sha256sum" > snap/remote-before.sha256
if cmp -s snap/orig-all.sha256 snap/remote-before.sha256; then echo "remote folder unchanged since the copy ($(wc -l < snap/orig-all.sha256) files)";
elif [ -f snap/delivered.sha256 ] && ssh aws "cd $D && sha256sum -c --quiet" < snap/delivered.sha256; then echo "remote folder is this lane's earlier delivery";
else echo "REMOTE CHANGED"; diff snap/orig-all.sha256 snap/remote-before.sha256 | head; exit 1; fi
ssh aws "mkdir -p /srv/qubes-lab/runs/completion-20261212/REV-999-PROOF/before && cd $D && cp -n README.md traces.md backport-equivalence.txt /srv/qubes-lab/runs/completion-20261212/REV-999-PROOF/before/"
for f in README.md traces.md backport-equivalence.txt logs/live/journal-traceback-2-after-patched.txt logs/unit/full-suite-failure-reasons.txt logs/probe-revision.txt; do
  scp -q work/$P/$f aws:$D/$f.rev999proof.tmp
  ssh aws "chmod 644 $D/$f.rev999proof.tmp && mv $D/$f.rev999proof.tmp $D/$f"
done
(cd work/$P && find . -type f | LC_ALL=C sort | xargs sha256sum) > snap/delivered.sha256
ssh aws "cd $D && find . -type f | LC_ALL=C sort | xargs sha256sum" > snap/remote-after.sha256
cmp snap/delivered.sha256 snap/remote-after.sha256 && echo "DELIVERED: remote folder equals the work folder ($(wc -l < snap/delivered.sha256) files)"
ssh aws "ls -la $D | head -12; ls /srv/qubes-lab/runs/completion-20261212/REV-999-PROOF/before"
