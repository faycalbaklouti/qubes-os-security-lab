#!/bin/bash
set -u
LANE=/srv/qubes-lab/runs/completion-20261212/UPSTREAM-DELTA-REVIEW-20261214
R=/srv/qubes-lab/runs/completion-20261212
cd $LANE/work/qubes-core-admin
git fetch -q https://github.com/QubesOS/qubes-core-admin.git '+refs/heads/release4.3:refs/remotes/up/release4.3' '+pull/1018/head:refs/remotes/pr/1018'
echo "release4.3 tip (GitHub now): $(git rev-parse --short=12 up/release4.3) $(git log -1 --format='%cI %s' up/release4.3)"
echo "=== files touched on release4.3 since a1bc31ab89 that our queued patches or open PRs also touch"
git diff --stat=120 a1bc31ab89 up/release4.3 -- qubes/api/internal.py qubes/firewall.py qubes/vm/mix/net.py qubes/storage/zfs.py qubes/tests/storage_zfs.py qubes/tests/api_internal.py qubes/vm/qubesvm.py | tail -9
P1=$R/EXP-U27/finding-01/patch/0001-api-internal-expire-temporary-firewall-rules-after-r.patch
P3=$R/IF7-fix/artifacts/qubes-core-admin-9855.patch
for spec in "a1bc31ab89:release4.3-before" "up/release4.3:release4.3-now(4.3.55)"; do
  ref=${spec%%:*}; name=${spec#*:}
  git checkout -q --detach $ref; git reset -q --hard $ref; git clean -qfd
  for p in $P1 $P3; do
    if git apply --check $p 2>/dev/null; then res=clean; elif git apply --check --3way $p 2>/dev/null; then res="clean with 3way"; else res=FAILS; fi
    echo "$name: $(basename $p): $res"
  done
done
git checkout -q --detach e4f81ba169bc; git reset -q --hard e4f81ba169bc; git clean -qfd
echo "=== #1018 against release4.3 now"
git merge-tree --write-tree --name-only --no-messages up/release4.3 refs/remotes/pr/1018 >/dev/null && echo "merge-tree #1018 into release4.3 tip: clean" || echo "merge-tree #1018: CONFLICT"
git diff a1bc31ab89 refs/remotes/pr/1018 | head -40
echo "=== is the docstring table still missing those rows on release4.3 tip?"
git show up/release4.3:qubes/vm/qubesvm.py | grep -n "Machine is \|return value    meaning" | head -20
