#!/bin/bash
# Build $S/ktree: pristine linux-7.3.5 (signed tarball) + the spec patches of origin/main applied
# exactly as rpm's %autopatch -p1 expands them (patch -p1 --fuzz=0 --no-backup-if-mismatch -f).
set -euo pipefail
S=/srv/qubes-lab/runs/2026-11-30-hostile2/improve/qubes-linux-kernel/scratch
WT=$S/wt-main
echo "STAGE extract $(date -u +%T)"
rm -rf $S/ktree && mkdir -p $S/ktree
tar -xf $WT/linux-7.3.5.tar -C $S/ktree --strip-components=1
cd $S/ktree
git init -q -b pristine
git config user.name faycalbaklouti
git config user.email faycalbaklouti@users.noreply.github.com
git config core.abbrev 12
echo "STAGE commit-pristine $(date -u +%T)"
git add -A >/dev/null
git commit -q -m "Linux 7.3.5 (linux-7.3.5.tar, signature verified)"
git tag v7.3.5
echo "STAGE spec-patches $(date -u +%T)"
for n in $(sed -n 's/^Patch\([0-9]*\):.*/\1/p' $WT/kernel.spec.in | sort -n); do
  p=$(sed -n "s/^Patch$n: *//p" $WT/kernel.spec.in)
  echo "applying Patch$n: $p"
  /usr/bin/patch -p1 --fuzz=0 --no-backup-if-mismatch -f -i $WT/$p
done
git add -A >/dev/null
git commit -q -m "Qubes spec patches Patch1..Patch63 (qubes-linux-kernel origin/main 74975ed)"
git tag qubes-base
git log --oneline | head -3
echo "KTREE_DONE"
