#!/bin/bash
# Unit arms of one revision. Usage: arms.sh <PR number> <branch> <test module> <production file>...
# N: the branch as committed; A: the base's production files with the branch's tests.
L=/srv/lanes/RESUBMIT-CODE-core-admin-w2c
n=$1; br=$2; mod=$3; shift 3
out=$L/logs/$n-final-arms.txt
: > $out
arm() {
  local wt=$1 name=$2 log=$L/logs/$n-final-$2.log
  $L/tools/ct.sh $wt ./run-tests $mod -v -p no:cacheprovider > $log 2>&1
  echo "$name rc=$? | $(grep -E '^(FAILED|ERROR) ' $log | sed 's/ - / : /' | cut -c1-170 | tr '\n' ' ') | $(tail -1 $log)" >> $out
}
cd $L/src/wt/rev-$n && git checkout -q -f --detach $br && git checkout -q d6f47cb4 -- "$@" || exit 1
echo "A tree: $(for f in "$@"; do echo "$f $(git rev-parse d6f47cb4:$f | cut -c1-8)"; done | tr '\n' ' ') tests of $(git rev-parse --short $br)" >> $out
arm rev-$n A-base-code-branch-tests &
echo "N tree: commit $(git -C $L/src/wt/new-$n rev-parse --short HEAD) tree $(git -C $L/src/wt/new-$n rev-parse --short 'HEAD^{tree}')" >> $out
arm new-$n N-branch &
wait
git -C $L/src/wt/rev-$n checkout -q -f --detach d6f47cb4
echo ARMS-DONE >> $out
