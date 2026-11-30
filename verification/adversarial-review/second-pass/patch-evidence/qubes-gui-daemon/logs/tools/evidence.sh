#!/bin/bash
# usage: evidence.sh <commit> <log-prefix> <production file>...
# "after": the commit as is.  "before": the same tree with the commit's
# production files taken from its parent, so the commit's new tests run
# against the code before the change.
set -u
C=$1; P=$2; shift 2
REPO=/srv/qubes-lab/repos/qubes-gui-daemon
IMP=/srv/qubes-lab/runs/2026-11-30-hostile2/improve/qubes-gui-daemon
WT=$IMP/scratch/ev
LOGS=$IMP/logs
if [ -e "$WT/.git" ]; then
  git -C "$WT" checkout -q -f --detach "$C" && git -C "$WT" clean -qfdx
else
  git -C "$REPO" worktree add -q --detach "$WT" "$C"
fi
{ echo "## AFTER: commit $(git -C "$WT" rev-parse --short "$C") $(git -C "$WT" log -1 --format=%s "$C")"
  bash $IMP/scratch/tools/suite.sh "$WT"; } > "$LOGS/$P-after.log" 2>&1
echo "after exit=$?"
git -C "$WT" checkout -q "$C^" -- "$@"
{ echo "## BEFORE: commit $(git -C "$WT" rev-parse --short "$C") with these production files from its parent $(git -C "$WT" rev-parse --short "$C^"): $*"
  bash $IMP/scratch/tools/suite.sh "$WT"; } > "$LOGS/$P-before.log" 2>&1
echo "before exit=$?"
git -C "$WT" checkout -q -f --detach "$C" && git -C "$WT" clean -qfdx
grep -h -E '^(PASS|FAIL)|exit=|NOT BUILT|SUITE RESULT|^## (AFTER|BEFORE)' "$LOGS/$P-before.log" "$LOGS/$P-after.log"
