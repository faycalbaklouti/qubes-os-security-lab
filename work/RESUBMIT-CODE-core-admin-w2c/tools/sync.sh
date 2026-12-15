#!/bin/bash
# Copy the lane's deliverables from this host to the lane dir on the lab host, and the answers and
# tree records of each council round to the council record there. Queue items are not copied here.
set -e
L=/srv/lanes/RESUBMIT-CODE-core-admin-w2c
R=/srv/qubes-lab/runs/completion-20261212
D=$R/RESUBMIT-CODE-core-admin-w2c
cd $L
ssh -o BatchMode=yes aws "mkdir -p $D/logs $D/lablogs $D/e2e $D/tools $D/rpms $D/proof-for-publish"
tar cf - PR-1019 PR-1021 PR-1022 PR-1023 PR-1024 | ssh -o BatchMode=yes aws "tar xf - -C $D"
tar cf - --exclude='full-*.log' logs | ssh -o BatchMode=yes aws "tar xf - -C $D"
tar cf - -C lablogs2 . | ssh -o BatchMode=yes aws "tar xf - -C $D/lablogs"
tar cf - e2e tools | ssh -o BatchMode=yes aws "tar xf - -C $D"
ssh -o BatchMode=yes aws "rm -rf $D/proof-for-publish && mkdir -p $D/proof-for-publish"
tar cf - -C proof-for-publish . | ssh -o BatchMode=yes aws "tar xf - -C $D/proof-for-publish"
for b in e2e-1024/build-*; do
  t=${b#e2e-1024/build-}
  [ -d $b/rpms ] || continue
  ssh -o BatchMode=yes aws "mkdir -p $D/rpms/$t"
  tar cf - -C $b rpms BUILD-INFO 2>/dev/null | ssh -o BatchMode=yes aws "tar xf - -C $D/rpms/$t"
done
scp -q -o BatchMode=yes notes/NOTES.md aws:$D/NOTES.md
for f in SUMMARY.md; do [ -f $f ] && scp -q -o BatchMode=yes $f aws:$D/$f; done
for n in 1019 1021 1022 1023 1024; do
  item=RESUBMIT-CODE-core-admin-w2c-PR$n
  for r in /srv/lanes/council/$item/round-*; do
    for f in RESPONSES.md TREE.txt; do
      [ -f $r/$f ] && scp -q -o BatchMode=yes $r/$f aws:$R/COUNCIL/$item/$(basename $r)/$f
    done
  done
  ssh -o BatchMode=yes aws "for r in $R/COUNCIL/$item/round-*; do echo \"$n \$(basename \$r): \$(grep -h RESULT \$r/SUMMARY.md | cut -c1-60) | responses \$(test -f \$r/RESPONSES.md && echo yes || echo NO) | tree \$(test -f \$r/TREE.txt && echo yes || echo -)\"; done"
done
ssh -o BatchMode=yes aws "du -sh $D; ls $D"
