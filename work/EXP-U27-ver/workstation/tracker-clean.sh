#!/bin/bash
# EXP-U27-ver: undo the staged leftovers of my failed publish in the tracker checkout (my folder and my README row only)
set -u
cd /srv/qubes-lab/tracker
N=proofs/QubesOS__qubes-core-admin__expire-on-resume
echo "before: $(git status --short | wc -l) entries, $(git status --short | grep -v "$N/" | tr '\n' ';')"
other=$(git status --short | grep -v -e "$N/" -e "^M  proofs/README.md$" | wc -l)
if [ "$other" != 0 ]; then echo "other changes present, not touching anything"; git status --short | grep -v "$N/" | head; exit 1; fi
git diff --cached -- proofs/README.md | grep "^+|" | cut -c1-120
git reset -q HEAD -- $N proofs/README.md
git checkout -- proofs/README.md
rm -rf $N
echo "after: $(git status --short | wc -l) entries; HEAD $(git rev-parse --short HEAD)"
