set -u
cd /work/core-admin
git config --global --add safe.directory '*'
mods="qubes.tests.init qubes.tests.api qubes.tests.vm.dispvm qubes.tests.vm.qubesvm qubes.tests.vm.mix.dvmtemplate qubes.tests.vm.adminvm qubes.tests.vm.init qubes.tests.api_admin"
rm -rf /work/unit; mkdir -p /work/unit
for ref in origin/release4.3 $(git rev-list --reverse origin/release4.3..r43-cancel-start-backport); do
  tag=$(git rev-parse --short=8 $ref)
  rm -rf /tmp/wt; git worktree prune; git worktree add -q --detach /tmp/wt $ref
  cd /tmp/wt
  python3 setup.py -q egg_info --egg-base test-packages > /dev/null 2>&1
  PYTHONPATH=test-packages:/work/qubes-core-qrexec QUBES_TEST=1 timeout 1500 python3 -m qubes.tests.run -v $mods > /work/unit/$tag.log 2>&1
  echo "$ref $tag $(git log -1 --format=%s HEAD | cut -c1-50) | $(grep -E '^(Ran|FAILED|OK)' /work/unit/$tag.log | tr '\n' ' ')" >> /work/unit/summary.txt
  grep -E "^(ERROR|FAIL): " /work/unit/$tag.log | sort -u > /work/unit/$tag.fails
  cd /work/core-admin
  git worktree remove --force /tmp/wt 2>/dev/null; git worktree prune
done
echo UNIT-DONE >> /work/unit/summary.txt
