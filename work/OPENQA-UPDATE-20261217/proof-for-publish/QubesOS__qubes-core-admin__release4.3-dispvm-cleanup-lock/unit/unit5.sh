
set -u
cd /work/core-admin
git config --global --add safe.directory '*'
mods="qubes.tests.init qubes.tests.vm.dispvm qubes.tests.vm.qubesvm qubes.tests.vm.mix.dvmtemplate qubes.tests.vm.adminvm qubes.tests.vm.init qubes.tests.api_admin"
rm -rf /work/unit5; mkdir -p /work/unit5
for ref in gh/release4.3 c-testonly b52143a5 release4.3-dispvm-cleanup-lock; do
  tag=$(echo $ref | tr '/' '_')
  rm -rf /tmp/wt; git worktree prune; git worktree add -q --detach /tmp/wt $ref
  cd /tmp/wt
  python3 setup.py -q egg_info --egg-base test-packages > /dev/null 2>&1
  PYTHONPATH=test-packages:/work/qubes-core-qrexec QUBES_TEST=1 timeout 1500 python3 -m qubes.tests.run -v $mods > /work/unit5/$tag.log 2>&1
  echo "$ref $(git rev-parse --short HEAD) $(grep -E '^(Ran|FAILED|OK)' /work/unit5/$tag.log | tr '\n' ' ') test_029: $(grep -E 'test_029_cleanup_waits_for_start' /work/unit5/$tag.log | grep -o '\.\.\. .*' | head -1)" >> /work/unit5/summary.txt
  grep -E "^(ERROR|FAIL): " /work/unit5/$tag.log | sort -u > /work/unit5/$tag.fails
  cd /work/core-admin
done
git worktree remove --force /tmp/wt 2>/dev/null; git worktree prune
