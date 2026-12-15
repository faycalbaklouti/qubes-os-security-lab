#!/bin/bash
# unit tests before/after for both repos, both branches
L=/srv/qubes-lab/runs/completion-20261212/EXP-U5-ver
cd $L/src
for br in u5v-r43 u5v-main; do
 for R in qubes-core-admin-client qubes-core-admin; do
  if [ $R = qubes-core-admin ]; then IMG=localhost/lending-r9-offhost-build-builddeps-core-dom0; T="-v qubes.tests.api_admin -k _events"; CODE=qubes/api/admin.py
  else IMG=localhost/l1-f41-build; T="qubesadmin.tests.events"; CODE=qubesadmin/events/__init__.py; fi
  rm -rf $L/ut; git -C $R worktree add -q -f $L/ut $br
  echo "=== $R $br (fix commit $(git -C $R rev-parse --short $br), base $(git -C $R rev-parse --short $br~1)) : BEFORE (test added, fix reverted in $CODE)"
  git -C $L/ut checkout -q $br~1 -- $CODE
  podman run --rm -v $L/ut:/src:Z -w /src $IMG sh -c "python3 -m unittest $T 2>&1 | tail -25"
  git -C $L/ut checkout -q $br -- $CODE
  echo "=== $R $br : AFTER"
  podman run --rm -v $L/ut:/src:Z -w /src $IMG sh -c "python3 -m unittest $T 2>&1 | tail -6"
  git -C $R worktree remove --force $L/ut
 done
done
