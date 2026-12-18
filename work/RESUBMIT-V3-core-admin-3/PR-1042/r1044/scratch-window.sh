#!/bin/bash
set -u
cd /srv/lanes/RESUBMIT-V3-core-admin-3/work/wt1042
for base in fb2b66d8 rev-c-1042; do
  git checkout -q -B scratch-window $base
  cat /srv/lanes/RESUBMIT-V3-core-admin-3/work/r1044/scratch-window.py >> qubes/tests/app.py
  git -c commit.gpgsign=false commit -q -a -m scratch
  echo "=== BASE $base ($(git log -1 --format=%h HEAD~1))"
  bash /srv/lanes/RESUBMIT-V3-core-admin-3/work/tools/ci-run.sh /srv/lanes/RESUBMIT-V3-core-admin-3/work/wt1042 scratch-window /srv/lanes/RESUBMIT-V3-core-admin-3/work/r1044/unit/scratch-$base "qubes/tests/app.py::TC_99_ScratchWindow -s" > /dev/null 2>&1
  grep -h "SCRATCH" /srv/lanes/RESUBMIT-V3-core-admin-3/work/r1044/unit/scratch-$base/tests.log
done
git checkout -q rev-c-1042 && git branch -D scratch-window >/dev/null && git status --short | head -3; git log --oneline -1
