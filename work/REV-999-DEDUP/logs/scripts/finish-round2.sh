#!/bin/bash
# Rebuild the lane's out/ folder from the work tree for the final commit: logs, proof folder, PR body, then the
# style checks on every text and on the tree. The check output is written after the texts exist, so it is copied in last.
# usage: finish-round2.sh   (on the lane host; no tests run here)
set -eu
W=/srv/lanes/REV-999-DEDUP/tmp/work
OUT=/srv/lanes/REV-999-DEDUP/out
SC=/root/.omo/agent/skills/qubes-description-quality/tools/style_check.py
REPO=QubesOS/qubes-core-admin
TITLE="firewall: schedule rule expiry on load and clone [sec:mid]"
rm -f $W/logs/full/stack1036.txt $W/logs/full/stack1036.fails
python3 $W/logs/assemble.py
python3 $W/logs/make-body.py
mkdir -p $OUT/planned
cp $W/planned/reply.md $W/planned/pr-body.md $W/planned/push.md $W/planned/*.patch $W/planned/*.bundle $OUT/planned/
PY=/srv/lanes/REV-999-DEDUP/tmp/venv/bin/python; test -x $PY || PY=python3
run() { echo "\$ style_check.py $*"; $PY $SC "$@" || echo "exit=$?"; echo; }
{
  echo "style_check.py $(sha256sum $SC | cut -c1-8), run $(date -u +%FT%TZ) on commit $(git -C $W/rev rev-parse HEAD)"
  echo "linguistic detectors: $($PY -c 'import spacy; print("spaCy", spacy.__version__)' 2>/dev/null || echo "skipped, spaCy is not installed")"
  echo
  ( cd $W && run --kind commit-msg --repo $REPO commit-msg.txt )
  ( cd $W && run --kind shape --git rev --base origin/main --repo $REPO --body planned/pr-body.md \
      --last-review 2026-12-14T11:42:00Z --push-time 2026-12-15T11:43:00Z )
  ( cd $W/planned && run --kind pr-body --repo $REPO --title "$TITLE" pr-body.md )
  ( cd $W/planned && run --kind reply --repo $REPO reply.md )
} > $W/logs/style-check.txt 2>&1
cp $W/logs/style-check.txt $OUT/logs/style-check.txt
cat $W/logs/style-check.txt
echo FINISH-DONE
