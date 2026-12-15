#!/bin/bash
# usage: run-1029n.sh <branch>
# Unit arms, three extra arms and the repository's CI commands for a #1029 candidate branch.
# Sequential and niced: this host is shared.
set -u
W=/srv/lanes/RESUBMIT-CODE-core-admin/work
R=$W/qubes-core-admin
T=$W/tools
B=${1:-rcca/1029-next}
BASE=54618967645f712a6cab3f412b29584d8a2a75d1
cd "$W"
say() { printf '\n### %s  [%s]\n' "$*" "$(date -u +%FT%TZ)"; }
export GIT_AUTHOR_NAME=arms GIT_AUTHOR_EMAIL=arms@localhost GIT_COMMITTER_NAME=arms GIT_COMMITTER_EMAIL=arms@localhost
t=$(git -C "$R" rev-parse --short=8 "$B^{tree}")
O=$W/PR-1029/unit-arms-$t
TESTS="qubes/tests/vm/mix/net.py qubes/tests/app.py -q -p no:cacheprovider"

say "unit arms for $B (commit $(git -C "$R" rev-parse "$B"), tree $t)"
rm -rf "$O"
nice -n 10 "$T/arms.sh" "$R" "$BASE" "$B" "$O" $TESTS > /dev/null 2>&1
cat "$O/arms.txt"

mutant() {
  local name=$1 dir=/var/tmp/rcca-$1
  rm -rf "$dir"; git -C "$R" worktree add -q --detach "$dir" "$B"
  ( cd "$dir" && python3 -c "$2" && git -c commit.gpgsign=false commit -q -am "$name" )
  git -C "$dir" rev-parse HEAD
  git -C "$R" worktree remove --force "$dir"
}

say "arm4: the head with only qubes/app.py reverted (the per-qube check without the first pass)"
idx=$(mktemp); export GIT_DIR; GIT_DIR=$(git -C "$R" rev-parse --absolute-git-dir)
GIT_INDEX_FILE=$idx git read-tree "$B"
entry=$(git ls-tree "$BASE" -- qubes/app.py)
GIT_INDEX_FILE=$idx git update-index --add --cacheinfo "$(echo "$entry" | awk '{print $1}'),$(echo "$entry" | awk '{print $3}'),qubes/app.py"
arm4=$(git commit-tree "$(GIT_INDEX_FILE=$idx git write-tree)" -p "$B" -m "arm4: head with only qubes/app.py reverted"); rm -f "$idx"; unset GIT_DIR
nice -n 10 "$T/ci-run.sh" "$R" "$arm4" "$O/arm4-no-first-pass" $TESTS
grep -E '^(FAILED|ERROR) |^E  .*(detach|Error)' "$O/arm4-no-first-pass/tests.log" | grep -v TC_80 | head -6

say "arm5: the head without the is_running() condition"
arm5=$(mutant arm5 '
p = "qubes/vm/mix/net.py"; t = open(p).read()
old = "            newvalue != self.netvm\n            and self.is_running()\n            and self.stubdom_xid != -1\n"
assert t.count(old) == 1
open(p, "w").write(t.replace(old, "            newvalue != self.netvm\n            and self.stubdom_xid != -1\n"))')
nice -n 10 "$T/ci-run.sh" "$R" "$arm5" "$O/arm5-no-running-check" $TESTS
grep -E '^(FAILED|ERROR) |^E  .*(Error)' "$O/arm5-no-running-check/tests.log" | grep -v TC_80 | head -6

say "arm6: the head with the vif test changed from truthiness to 'is not None' (an empty vif directory must not refuse)"
arm6=$(mutant arm6 '
p = "qubes/vm/mix/net.py"; t = open(p).read()
old = "\"/local/domain/{}/device/vif\".format(self.stubdom_xid)\n            )\n        ):"
assert t.count(old) == 1
open(p, "w").write(t.replace(old, "\"/local/domain/{}/device/vif\".format(self.stubdom_xid)\n            )\n            is not None\n        ):"))')
git -C "$R" diff "$B" "$arm6" -- qubes/vm/mix/net.py | sed -n '5,20p'
nice -n 10 "$T/ci-run.sh" "$R" "$arm6" "$O/arm6-not-none-check" $TESTS
grep -E '^(FAILED|ERROR) |^E  .*(Error)' "$O/arm6-not-none-check/tests.log" | grep -v TC_80 | head -6
echo "N-ARMS-DONE"

say "the repository's CI commands on $B (tree $t)"
rm -rf "$W/PR-1029/ci-$t"
nice -n 10 "$T/ci-run.sh" "$R" "$B" "$W/PR-1029/ci-$t"
tail -n 3 "$W/PR-1029/ci-$t/pylint.log"; tail -n 2 "$W/PR-1029/ci-$t/mypy.log"; tail -n 2 "$W/PR-1029/ci-$t/black.log"
echo "new failing ids against main: $(comm -13 "$W/ci/main/failed-ids.txt" "$W/PR-1029/ci-$t/failed-ids.txt" | wc -l); fixed against main: $(comm -23 "$W/ci/main/failed-ids.txt" "$W/PR-1029/ci-$t/failed-ids.txt" | wc -l)"
echo "N-CI-DONE"
say "all done"
echo "N-ALL-DONE"
