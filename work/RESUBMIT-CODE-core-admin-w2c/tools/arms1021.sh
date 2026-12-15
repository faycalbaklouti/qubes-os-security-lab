#!/bin/bash
# Unit arms for the PR 1021 revision, with the worktree's (or the branch's) test file. Usage: arms1021.sh [worktree|branch]
# N: branch template; A: base template; M1: the override only when read-only is not set;
# M2: the stored options changed in place; M3: read-only=yes for every required device.
L=/srv/lanes/RESUBMIT-CODE-core-admin-w2c
W=$L/src/wt
src=${1:-worktree}
out=$L/logs/1021-final-arms.txt
: > $out
T=qubes/tests/vm/qubesvm.py
X=templates/libvirt/xen.xml
prep() {
  local wt=$1
  cd $W/$wt && git checkout -q -f --detach d6f47cb4 || exit 1
  if [ "$src" = worktree ]; then cp $W/new-1021/$T $T; cp $W/new-1021/$X $X; else git checkout -q $src -- $T $X; fi
}
arm() {
  local wt=$1 name=$2 sel=$3 log=$L/logs/1021-final-$2.log
  $L/tools/ct.sh $wt ./run-tests $T -k "$sel" -v -p no:cacheprovider > $log 2>&1
  echo "$name rc=$? | $(grep -E '^(FAILED|ERROR) ' $log | sed 's/ - / : /' | cut -c1-150 | tr '\n' ' ') | $(grep -E '^E   ' $log | head -3 | cut -c1-140 | tr '\n' ' ') | $(tail -1 $log)" >> $out
}
prep rev-1021; git checkout -q d6f47cb4 -- $X
arm rev-1021 A-base-template test_617 &
prep rev-1021b; sed -i "s/{% if device.mode == 'r' %}/{% if device.mode == 'r' and 'read-only' not in options %}/" $X
git diff --quiet -- $X && echo "M1 mutation did not apply" >> $out
arm rev-1021b M1-only-when-unset test_617 &
wait
prep rev-1021; sed -i "s/{% set options = dict(options, \*\*{'read-only': 'yes'}) %}/{% if options.update({'read-only': 'yes'}) %}{% endif %}/" $X
grep -q "options.update" $X || echo "M2 mutation did not apply" >> $out
arm rev-1021 M2-stored-options-changed test_617 &
prep rev-1021b; sed -i "s/{% if device.mode == 'r' %}/{% if true %}/" $X
grep -q "if true" $X || echo "M3 mutation did not apply" >> $out
arm rev-1021b M3-always-read-only test_617 &
wait
for w in rev-1021 rev-1021b; do git -C $W/$w checkout -q -f --detach d6f47cb4; done
$L/tools/ct.sh new-1021 ./run-tests $T -v -p no:cacheprovider > $L/logs/1021-final-N-branch.log 2>&1
echo "N-branch (whole module) rc=$? | $(grep -E '^(FAILED|ERROR) ' $L/logs/1021-final-N-branch.log | cut -c1-150 | tr '\n' ' ') | $(tail -1 $L/logs/1021-final-N-branch.log)" >> $out
echo ARMS-DONE >> $out
