#!/bin/bash
set -u
cd /srv/lanes/RESUBMIT-V3-core-admin-3/work/wt1042
git add qubes/tests/app.py qubes/tests/vm/mix/net.py && git commit -q --amend -F /srv/lanes/RESUBMIT-V3-core-admin-3/work/r1044/msg-tests.txt
T=$(git rev-parse HEAD)
echo "final $(git rev-parse --short HEAD) tree $(git rev-parse HEAD^{tree})"
git diff --numstat fb2b66d8 HEAD
git branch -f arm-prev-1044 370d5942 && git branch -f arm-main-1044 fb2b66d8
for b in arm-prev-1044 arm-main-1044; do git checkout -q $b && git cherry-pick $T >/dev/null && echo "$b $(git rev-parse --short HEAD)"; done
git checkout -q rev-c-1042
for arm in rev-c-1042 arm-prev-1044 arm-main-1044; do
  echo "=== ARM $arm"
  bash /srv/lanes/RESUBMIT-V3-core-admin-3/work/tools/ci-run.sh /srv/lanes/RESUBMIT-V3-core-admin-3/work/wt1042 $arm /srv/lanes/RESUBMIT-V3-core-admin-3/work/r1044/unit/$arm qubes/tests/app.py::TC_90_Qubes::test_213_default_netvm_change_firewall qubes/tests/app.py::TC_90_Qubes::test_208_default_netvm_change qubes/tests/app.py::TC_90_Qubes::test_209_default_netvm_reset qubes/tests/vm/mix/net.py 2>&1 | tail -4
  grep -E "^(FAILED|ERROR) " /srv/lanes/RESUBMIT-V3-core-admin-3/work/r1044/unit/$arm/tests.log | cut -c1-200
done
