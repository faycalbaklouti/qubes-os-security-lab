#!/bin/bash
# Copy the rebuilt proof folder and the lane files to the lab host lane dir,
# then check the published copy against the build.
set -eu
L=/srv/lanes/FORUM-TB-FREEZE-20261218
R=/srv/qubes-lab/runs/completion-20261212/FORUM-TB-FREEZE-20261218
NAME=whonix__tor-browser__preloaded-disposable-freeze
OUT=$L/tmp/fix/rebuild/out/$NAME
[ -f "$OUT/README.md" ] || { echo "no build in $OUT"; exit 1; }
rsync -a --delete "$OUT/" "aws:$R/proof-for-publish/$NAME/"
scp -q "$L/drafts-work/forum-reply.md" "$L/drafts-work/forum-facts.md" "$L/drafts-work/PLAN.md" "aws:$R/drafts/"
scp -q "$L/NOTES.md" "aws:$R/notes/NOTES.md"
scp -q "$L/scripts/tbf_table.py" "$L/scripts/rebuild-proof.sh" "$L/scripts/sync-final.sh" "aws:$R/work/scripts/"
scp -q "$L/proof-stage/capture-kit/tb-freeze-capture.sh" "$L/proof-stage/capture-kit/tbf_symbolize.py" "aws:$R/work/scripts/"
for item in FORUM-TB-FREEZE-20261218-capture-kit FORUM-TB-FREEZE-20261218-forum-reply; do
  rsync -a "/srv/lanes/council/$item/" "aws:/srv/qubes-lab/runs/completion-20261212/COUNCIL/$item/"
done
scp -q "$L/SUMMARY.md" "aws:$R/SUMMARY.md"
ssh aws "cd $R/proof-for-publish/$NAME && find . -type f -print0 | xargs -0 sha256sum | LC_ALL=C sort -k2" > "$L/tmp/fix/published.sha"
(cd "$OUT" && find . -type f -print0 | xargs -0 sha256sum | LC_ALL=C sort -k2) | diff - "$L/tmp/fix/published.sha" && echo "published copy matches the build"
ssh aws "cd /srv/qubes-lab/tracker && for f in \$(cd $R/proof-for-publish && find $NAME -type f); do git check-ignore -v proofs/\$f; done" || true
echo SYNC-DONE
