#!/bin/sh
# Run on aws2 after deliver.py. Proof and report folders are mirrored with --delete; work/ gets no deletes.
set -eu
O=/srv/lanes/COMMUNITY-SEC-DRAFT/out
R=/srv/qubes-lab/runs/completion-20261212
D=$R/COMMUNITY-SEC-DRAFT

# The drop 1 OpenBSD folder of the 14 Dec drafts is replaced by the drop 1 and 2 folder: move it aside, never publish it.
ssh -n aws "set -e; cd $D; if [ -d proof-for-publish/Nio692001__qubes-bsd-guests__openbsd-drop1-base-errata ]; then mkdir -p work/superseded; mv proof-for-publish/Nio692001__qubes-bsd-guests__openbsd-drop1-base-errata work/superseded/; fi; mkdir -p proof-for-publish reports work"

for f in alex-schose__qubes-mcp__v1.2.0-review slchris__qubes-air__direct-transport-calls Nio692001__qubes-bsd-guests__openbsd-base-errata; do
  rsync -a --delete "$O/proof-for-publish/$f/" "aws:$D/proof-for-publish/$f/"
done
rsync -a --delete "$O/reports/" "aws:$D/reports/"
rsync -a "$O/delivery/DUPLICATE-SEARCH.md" "aws:$D/DUPLICATE-SEARCH.md"
rsync -a --exclude proof-for-publish --exclude reports --exclude 'SUMMARY*.md' "$O/" "aws:$D/work/"
rsync -a "$O/SUMMARY.md" "aws:$D/SUMMARY.md"

ssh -n aws "cd $D && ls proof-for-publish reports && ls work/superseded 2>/dev/null | head"
