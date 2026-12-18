set -u
cd /work/core-admin
git config --global --add safe.directory '*'
rm -rf /work/arms; mkdir -p /work/arms
run_mods() {
  ref=$1; out=$2; shift 2
  rm -rf /tmp/wt; git worktree prune; git worktree add -q --detach /tmp/wt $ref
  (cd /tmp/wt && python3 setup.py -q egg_info --egg-base test-packages > /dev/null 2>&1; PYTHONPATH=test-packages:/work/qubes-core-qrexec QUBES_TEST=1 timeout 1500 python3 -m qubes.tests.run -v "$@" > $out 2>&1)
  echo "$ref $(git rev-parse --short=8 $ref) tree $(git rev-parse --short=8 $ref^{tree}) | $(grep -E '^(Ran|FAILED|OK)' $out | tr '\n' ' ') | test_011: $(grep -E 'test_011_call_cancelled_closes_connection' $out | grep -o '\.\.\. .*' | head -1)" >> /work/arms/summary.txt
  git worktree remove --force /tmp/wt 2>/dev/null; git worktree prune
}
run_mods arm-testonly /work/arms/testonly.log qubes.tests.api
run_mods r43-cancel-start-backport /work/arms/series.log qubes.tests.api
run_mods arm-noprereq /work/arms/noprereq.log qubes.tests.api
grep -A12 -E '^(FAIL|ERROR): test_011' /work/arms/testonly.log | head -20 > /work/arms/testonly-fail.txt
grep -A12 -E '^(FAIL|ERROR): test_011' /work/arms/noprereq.log | head -20 > /work/arms/noprereq-fail.txt
run_mods r43-cancel-start-backport /work/arms/final-8mod.log qubes.tests.init qubes.tests.api qubes.tests.vm.dispvm qubes.tests.vm.qubesvm qubes.tests.vm.mix.dvmtemplate qubes.tests.vm.adminvm qubes.tests.vm.init qubes.tests.api_admin
grep -E "^(ERROR|FAIL): " /work/arms/final-8mod.log | sort -u > /work/arms/final-8mod.fails
files="qubes/api/__init__.py qubes/utils.py qubes/vm/qubesvm.py qubes/vm/__init__.py qubes/tests/api.py qubes/tests/init.py qubes/tests/integ/basic.py qubes/tests/integ/dispvm.py"
for c in origin/release4.3 $(git rev-list --reverse origin/release4.3..r43-cancel-start-backport); do
  rm -rf /tmp/wt; git worktree prune; git worktree add -q --detach /tmp/wt $c
  (cd /tmp/wt && PYTHONPATH=test-packages:/work/qubes-core-qrexec timeout 900 python3 -m pylint --rcfile=.pylintrc $files > /work/arms/pylint-$(git rev-parse --short=8 HEAD).log 2>&1; rc=$?; echo "$(git rev-parse --short=8 HEAD) $(git log -1 --format=%s HEAD | cut -c1-55) | pylint rc=$rc | $(grep -oE 'rated at [0-9.]+/10' /work/arms/pylint-$(git rev-parse --short=8 HEAD).log) | $(grep -oE '\(too-many-lines\)|\(inconsistent-return-statements\)|\(useless-suppression\)' /work/arms/pylint-$(git rev-parse --short=8 HEAD).log | sort | uniq -c | tr '\n' ' ')" >> /work/arms/pylint-per-commit.txt; black -l80 --check $files >/dev/null 2>&1; echo "   black rc=$?" >> /work/arms/pylint-per-commit.txt)
  git worktree remove --force /tmp/wt 2>/dev/null; git worktree prune
done
rm -rf /tmp/wt; git worktree prune; git worktree add -q --detach /tmp/wt r43-cancel-start-backport
python3 /work/shield_order_check.py /tmp/wt > /work/arms/shield-order.txt 2>&1; echo "rc=$?" >> /work/arms/shield-order.txt
git worktree remove --force /tmp/wt; git worktree prune
echo ARMS-DONE >> /work/arms/summary.txt
