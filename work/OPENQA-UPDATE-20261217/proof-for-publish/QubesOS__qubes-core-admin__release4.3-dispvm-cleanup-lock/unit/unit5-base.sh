
set -u
cd /work/core-admin
git config --global --add safe.directory '*'
mods="qubes.tests.init qubes.tests.vm.dispvm qubes.tests.vm.qubesvm qubes.tests.vm.mix.dvmtemplate qubes.tests.vm.adminvm qubes.tests.vm.init qubes.tests.api_admin"
git worktree prune
rm -rf /tmp/wtb
git worktree add -q --detach /tmp/wtb gh/release4.3 || exit 3
cd /tmp/wtb || exit 4
python3 setup.py -q egg_info --egg-base test-packages > /dev/null 2>&1
PYTHONPATH=test-packages:/work/qubes-core-qrexec QUBES_TEST=1 timeout 1500 python3 -m qubes.tests.run -v $mods > /work/unit5/gh_release4.3.log 2>&1
echo "gh/release4.3 $(git rev-parse --short HEAD) $(grep -E '^(Ran|FAILED|OK)' /work/unit5/gh_release4.3.log | tr '\n' ' ') test_029: $(grep -E 'test_029_cleanup_waits_for_start' /work/unit5/gh_release4.3.log | grep -o '\.\.\. .*' | head -1)" > /work/unit5/summary-base.txt
grep -E "^(ERROR|FAIL): " /work/unit5/gh_release4.3.log | sort -u > /work/unit5/gh_release4.3.fails
cd /work/core-admin; git worktree remove --force /tmp/wtb; git worktree prune
