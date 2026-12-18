#!/bin/bash
# Three arms of the entry point test with clean bases: main plus only the test commit; the branch head; the head with
# the fix commit reverted. Prints the assertion of each failing arm. usage: three-arms-ep2.sh
set -u
S=/srv/lanes/PERF-QUBESD-START-MORE-20261218
REPO=$S/src/qubes-core-admin
WT=$S/src/arms-ep2
T=qubes/tests/init.py::TC_41_Utils_EntryPoint
git -C "$REPO" worktree add -q --detach "$WT" origin/main
cd "$WT"
export GIT_COMMITTER_NAME=faycalbaklouti GIT_COMMITTER_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
run() { bash $S/out/bench/ci.sh "$WT" "$T" | grep -E "passed|failed|^E  .*(called|Called|Error)" | head -4; }
git cherry-pick af882cdb > /dev/null && echo "== arm main + test commit only ($(git log -1 --format=%h)):" && run
git checkout -q -f --detach entry-points-once && echo "== arm fix ($(git log -1 --format=%h)):" && run
git revert --no-commit 34a2a472 && echo "== arm reverted (fix commit reverted):" && run
git revert --abort 2>/dev/null; git -C "$REPO" worktree remove --force "$WT"
