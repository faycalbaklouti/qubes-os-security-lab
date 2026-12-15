#!/bin/bash
# Unit arms for the PR 1024 revision. Usage: arms1024.sh <branch> <label> [<guard-branch>]
# A: base backup.py with the head's tests; B: first commit's backup.py with the head's tests;
# G: the earlier guard form of the second commit with the head's tests; C: the first commit as
# committed; S: the head's TC_20 tests 200 times in a row; D: a hang must fail test_030.
L=/srv/lanes/RESUBMIT-CODE-core-admin-w2c
br=${1:-w2c-1024}
lb=${2:-r4}
guard=${3:-}
cd $L/src/wt/rev-1024 || exit 1
out=$L/logs/1024-$lb-arms.txt
: > $out
arm() {
  local name=$1 log=$L/logs/1024-$lb-$1.log
  $L/tools/ct.sh rev-1024 ./run-tests qubes/tests/backup.py -v -p no:cacheprovider > $log 2>&1
  echo "$name rc=$? | $(grep -E '^(FAILED|ERROR) ' $log | sed 's/ - .*//' | tr '\n' ' ') | $(tail -1 $log)" >> $out
}
git checkout -q -f d6f47cb4 && git checkout -q $br -- qubes/tests/backup.py
echo "A tree: backup.py $(git rev-parse d6f47cb4:qubes/backup.py | cut -c1-8) tests $(git rev-parse $br:qubes/tests/backup.py | cut -c1-8)" >> $out
arm A-base-code-head-tests
git checkout -q $br~1 -- qubes/backup.py
echo "B tree: backup.py $(git rev-parse $br~1:qubes/backup.py | cut -c1-8) tests $(git rev-parse $br:qubes/tests/backup.py | cut -c1-8)" >> $out
arm B-commit1-code-head-tests
if [ -n "$guard" ]; then
  git checkout -q $guard -- qubes/backup.py
  echo "G tree: backup.py $(git rev-parse $guard:qubes/backup.py | cut -c1-8) (guard form: put QUEUE_ERROR only if send_task is not done) tests $(git rev-parse $br:qubes/tests/backup.py | cut -c1-8)" >> $out
  arm G-guard-form-head-tests
fi
git checkout -q -f $br~1
echo "C tree: commit $(git rev-parse --short HEAD)" >> $out
arm C-commit1
git checkout -q -f --detach $br
echo "S tree: commit $(git rev-parse --short HEAD)" >> $out
$L/tools/ct.sh rev-1024 sh -c 'n=0; for i in $(seq 200); do python3 -m pytest -q -x -p no:cacheprovider qubes/tests/backup.py -k TC_20 >/tmp/s.log 2>&1 || { echo "run $i failed"; tail -30 /tmp/s.log; break; }; n=$i; done; echo "stress: $n of 200 runs passed"' > $L/logs/1024-$lb-stress.log 2>&1
echo "S $(tail -1 $L/logs/1024-$lb-stress.log)" >> $out
git checkout -q -f --detach $br
python3 - <<'PY'
p = "qubes/backup.py"
s = open(p).read()
old = "            asyncio.ensure_future(self._cancel_on_error(vmproc_task, send_task))\n"
assert old in s
open(p, "w").write(s.replace(old, ""))
PY
echo "D tree: head $(git rev-parse --short $br) without the vmproc-to-sender cancel link" >> $out
$L/tools/ct.sh rev-1024 ./run-tests qubes/tests/backup.py -v -p no:cacheprovider -k test_030 > $L/logs/1024-$lb-D-hang-in-target-error.log 2>&1
echo "D-hang-in-target-error rc=$? | $(grep -E '^(FAILED|ERROR) ' $L/logs/1024-$lb-D-hang-in-target-error.log | sed 's/ - .*//' | tr '\n' ' ') | $(grep -E 'did not end' $L/logs/1024-$lb-D-hang-in-target-error.log | head -1 | cut -c1-100) | $(tail -1 $L/logs/1024-$lb-D-hang-in-target-error.log)" >> $out
git checkout -q -f d6f47cb4
echo ARMS-DONE >> $out
