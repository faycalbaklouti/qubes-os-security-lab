#!/bin/bash
# Unit arms for the PR 1023 revision. Usage: arms1023.sh <branch>
# A: base misc.py with the branch's tests; M1: the enforce() call removed, constant kept;
# M2: "<=" turned into "<"; N: the branch as committed.
L=/srv/lanes/RESUBMIT-CODE-core-admin-w2c
br=${1:-w2c-1023}
out=$L/logs/1023-r3-arms.txt
: > $out
arm() {
  local wt=$1 name=$2 log=$L/logs/1023-r3-$2.log
  $L/tools/ct.sh $wt ./run-tests qubes/tests/api_misc.py -v -p no:cacheprovider > $log 2>&1
  echo "$name rc=$? | $(grep -E '^(FAILED|ERROR) ' $log | sed 's/ - / : /' | cut -c1-150 | tr '\n' ' ') | $(tail -1 $log)" >> $out
}
cd $L/src/wt/rev-1023 && git checkout -q -f --detach d6f47cb4 && git checkout -q $br -- qubes/tests/api_misc.py
arm rev-1023 A-base-code-branch-tests &
cd $L/src/wt/mut-1023a && git checkout -q -f --detach $br && python3 - <<'PY'
import re
p = "qubes/api/misc.py"
s = open(p).read()
new = re.sub(r"        self\.enforce\(\n            len\(keys\) <= MAX_REQUESTED_FEATURES,\n            reason=\"Too many features requested\",\n        \)\n", "", s)
assert new != s
open(p, "w").write(new)
PY
arm mut-1023a M1-no-enforce &
cd $L/src/wt/mut-1023b && git checkout -q -f --detach $br && sed -i 's/len(keys) <= MAX_REQUESTED_FEATURES/len(keys) < MAX_REQUESTED_FEATURES/' qubes/api/misc.py && git diff --stat | tail -1 >> $out
arm mut-1023b M2-less-than &
wait
arm new-1023 N-branch
for w in rev-1023 mut-1023a mut-1023b; do git -C $L/src/wt/$w checkout -q -f --detach d6f47cb4; done
echo ARMS-DONE >> $out
