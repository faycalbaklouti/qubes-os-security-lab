#!/bin/bash
# Session 4 (Claude Fable 5.2): the repository's CI commands and the unit arms on the final
# trees of rcca/1029 and rcca/1032, and the package build for #1029. Sequential, niced: aws2 is shared.
set -u
W=/srv/lanes/RESUBMIT-CODE-core-admin/work
R=$W/qubes-core-admin
T=$W/tools
cd "$W"
say() { printf '\n### %s  [%s]\n' "$*" "$(date -u +%FT%TZ)"; }
export GIT_AUTHOR_NAME=arms GIT_AUTHOR_EMAIL=arms@localhost GIT_COMMITTER_NAME=arms GIT_COMMITTER_EMAIL=arms@localhost

t1029=$(git -C "$R" rev-parse --short=8 'rcca/1029^{tree}')
t1032=$(git -C "$R" rev-parse --short=8 'rcca/1032^{tree}')

say "build the package for #1029 (tree $t1029)"
mkdir -p "$W/live/old"
[ -e "$W/live/rpms/qubes-core-dom0-4.3.55-1.rcca1029.fc41.noarch.rpm" ] && [ ! -e "$W/live/old/qubes-core-dom0-4.3.55-1.rcca1029.tree-9be041c0.rpm" ] && \
  mv "$W/live/rpms/qubes-core-dom0-4.3.55-1.rcca1029.fc41.noarch.rpm" "$W/live/old/qubes-core-dom0-4.3.55-1.rcca1029.tree-9be041c0.rpm"
[ -d "$W/live/build-1029" ] && [ ! -d "$W/live/old/build-1029-tree-9be041c0" ] && cp -a "$W/live/build-1029" "$W/live/old/build-1029-tree-9be041c0" && cp "$W/live/build-1029.log" "$W/live/old/build-1029-tree-9be041c0.log"
nice -n 10 "$T/build-rpm.sh" 1029 > "$W/live/build-1029.log" 2>&1; echo "build exit=$?"
tail -n 12 "$W/live/build-1029.log"
echo "S4-BUILD-1029-DONE"

say "unit arms for #1029 on tree $t1029"
rm -rf "$W/PR-1029/unit-arms-$t1029"
nice -n 10 "$T/arms.sh" "$R" origin/main rcca/1029 "$W/PR-1029/unit-arms-$t1029" qubes/tests/vm/mix/net.py qubes/tests/app.py -q -p no:cacheprovider > /dev/null 2>&1
cat "$W/PR-1029/unit-arms-$t1029/arms.txt"

say "arm4 for #1029: the head with only qubes/app.py reverted (the per-qube check without the first pass)"
idx=$(mktemp); export GIT_DIR=$(git -C "$R" rev-parse --absolute-git-dir)
GIT_INDEX_FILE=$idx git read-tree rcca/1029
entry=$(git ls-tree origin/main -- qubes/app.py)
GIT_INDEX_FILE=$idx git update-index --add --cacheinfo "$(echo "$entry" | awk '{print $1}'),$(echo "$entry" | awk '{print $3}'),qubes/app.py"
arm4=$(git commit-tree "$(GIT_INDEX_FILE=$idx git write-tree)" -p rcca/1029 -m "arm4: head with only qubes/app.py reverted"); rm -f "$idx"; unset GIT_DIR
nice -n 10 "$T/ci-run.sh" "$R" "$arm4" "$W/PR-1029/unit-arms-$t1029/arm4-no-first-pass" qubes/tests/vm/mix/net.py qubes/tests/app.py -q -p no:cacheprovider
grep -E '^(FAILED|ERROR) |^E  .*(detach|Error)' "$W/PR-1029/unit-arms-$t1029/arm4-no-first-pass/tests.log" | grep -v TC_80 | head -6

say "arm5 for #1029: the head without the is_running() condition"
rm -rf /var/tmp/rcca-arm5; git -C "$R" worktree add -q --detach /var/tmp/rcca-arm5 rcca/1029
( cd /var/tmp/rcca-arm5 && python3 - <<'PY'
p = "qubes/vm/mix/net.py"
t = open(p).read()
old = "            newvalue != self.netvm\n            and self.is_running()\n            and self.stubdom_xid != -1\n"
assert t.count(old) == 1
open(p, "w").write(t.replace(old, "            newvalue != self.netvm\n            and self.stubdom_xid != -1\n"))
PY
git -c commit.gpgsign=false commit -q -am "arm5: head without the is_running() condition" )
arm5=$(git -C /var/tmp/rcca-arm5 rev-parse HEAD); git -C "$R" worktree remove --force /var/tmp/rcca-arm5
nice -n 10 "$T/ci-run.sh" "$R" "$arm5" "$W/PR-1029/unit-arms-$t1029/arm5-no-running-check" qubes/tests/vm/mix/net.py qubes/tests/app.py -q -p no:cacheprovider
grep -E '^(FAILED|ERROR) |^E  .*(Error)' "$W/PR-1029/unit-arms-$t1029/arm5-no-running-check/tests.log" | grep -v TC_80 | head -6
echo "S4-ARMS-1029-DONE"

say "full CI commands on rcca/1029 (tree $t1029)"
rm -rf "$W/PR-1029/ci-$t1029"
nice -n 10 "$T/ci-run.sh" "$R" rcca/1029 "$W/PR-1029/ci-$t1029"
tail -n 3 "$W/PR-1029/ci-$t1029/pylint.log"; tail -n 2 "$W/PR-1029/ci-$t1029/mypy.log"; tail -n 2 "$W/PR-1029/ci-$t1029/black.log"
echo "new failing ids against main: $(comm -13 "$W/ci/main/failed-ids.txt" "$W/PR-1029/ci-$t1029/failed-ids.txt" | wc -l); fixed against main: $(comm -23 "$W/ci/main/failed-ids.txt" "$W/PR-1029/ci-$t1029/failed-ids.txt" | wc -l)"
echo "S4-CI-1029-DONE"

say "unit arms for #1032 on tree $t1032"
rm -rf "$W/PR-1032/unit-arms-$t1032"
nice -n 10 "$T/arms.sh" "$R" origin/main rcca/1032 "$W/PR-1032/unit-arms-$t1032" qubes/tests/ext_admin.py -q -p no:cacheprovider > /dev/null 2>&1
cat "$W/PR-1032/unit-arms-$t1032/arms.txt"

say "full CI commands on rcca/1032 (tree $t1032)"
rm -rf "$W/PR-1032/ci-$t1032"
nice -n 10 "$T/ci-run.sh" "$R" rcca/1032 "$W/PR-1032/ci-$t1032"
tail -n 3 "$W/PR-1032/ci-$t1032/pylint.log"; tail -n 2 "$W/PR-1032/ci-$t1032/mypy.log"; tail -n 2 "$W/PR-1032/ci-$t1032/black.log"
echo "new failing ids against main: $(comm -13 "$W/ci/main/failed-ids.txt" "$W/PR-1032/ci-$t1032/failed-ids.txt" | wc -l); fixed against main: $(comm -23 "$W/ci/main/failed-ids.txt" "$W/PR-1032/ci-$t1032/failed-ids.txt" | wc -l)"
echo "S4-CI-1032-DONE"
say "all done"
echo "S4-ALL-DONE"
