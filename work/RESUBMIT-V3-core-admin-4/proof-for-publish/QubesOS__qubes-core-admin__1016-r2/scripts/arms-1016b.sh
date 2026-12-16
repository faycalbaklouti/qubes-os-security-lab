#!/bin/bash
# Unit arms for the PR 1016 revision after round 7 (skip on the scripts' presence beside the tests).
set -u
S=<workdir>; W=$S/wt/c1016; C=f41-test
PP=test-packages:/opt/qubes-core-qrexec
t() { podman exec -w /w/c1016 -e QUBES_TEST_SKIP_DEP=1 -e PYTHONPATH=$PP $C ./run-tests -q -p no:cacheprovider qubes/tests/rpc_getdate.py 2>&1 | grep -E 'passed|failed|skipped|FAILED|not raised|!=' | cut -c1-200; }
u() { podman exec -w "$1" -e QUBES_TEST_SKIP_DEP=1 -e PYTHONPATH="$2" $C python3 -W ignore -m unittest -v $3 2>&1 | grep -E '^(Ran|OK|FAILED)|FileNotFoundError|skipped' | sort | uniq -c | sed 's/^ *//' | cut -c1-200; }
cd $W
echo "# PR 1016 revision, unit arms. $(date -u +%FT%TZ); container $C (image localhost/rev999-f41, Fedora 41, $(podman exec $C python3 --version), $(podman exec $C python3 -m pytest --version 2>&1 | tail -1))"
echo "# commit $(git rev-parse HEAD) (tree $(git rev-parse 'HEAD^{tree}')) in a plain clone; changes: $(git status --short | wc -l)"
echo "# \$ PYTHONPATH=test-packages:<qubes-core-qrexec> ./run-tests -q -p no:cacheprovider qubes/tests/rpc_getdate.py"
echo "--- arm 1: the commit (fix + tests)"; t
git show 54618967:qubes-rpc/qubes.GetDate > qubes-rpc/qubes.GetDate; git show 54618967:qvm-tools/qvm-sync-clock > qvm-tools/qvm-sync-clock
echo "--- arm 2: qubes-rpc/qubes.GetDate and qvm-tools/qvm-sync-clock from main 54618967 (fix reverted), tests kept"; t
git checkout -q HEAD -- qubes-rpc/qubes.GetDate qvm-tools/qvm-sync-clock
echo "--- arm 3: the commit again"; t
sed -i '/            p.kill()/d' qubes-rpc/qubes.GetDate qvm-tools/qvm-sync-clock
echo "--- mutation 1: both p.kill() lines removed: both tests must fail"; t
git checkout -q HEAD -- qubes-rpc/qubes.GetDate qvm-tools/qvm-sync-clock
python3 - <<'PY'
p = "qvm-tools/qvm-sync-clock"
lines = open(p).read().split("\n")
read = [l for l in lines if "p.stdout.read(36)" in l][0]
lines.remove(read)
i = [n for n, l in enumerate(lines) if "with clockvm.run_service" in l][0]
lines.insert(i + 1, read)
open(p, "w").write("\n".join(lines))
PY
echo "--- mutation 2: qvm-sync-clock reads before it waits: its test must fail"; git diff --stat | tail -1; t
git checkout -q HEAD -- qvm-tools/qvm-sync-clock
echo "--- black -l80 --check on the new test module (CI's black runs on qubes/)"
podman exec -w /w/c1016 $C black -l80 --check qubes/tests/rpc_getdate.py qubes/tests/__init__.py 2>&1 | tail -2
echo "--- git status and diff stat against main"
find qubes-rpc qvm-tools -name __pycache__ -exec rm -rf {} + ; rm -rf .coverage test-packages/qubes.egg-info
git status --short | wc -l; git diff --stat 54618967 | tail -6
echo "--- in a git worktree whose git directory the container can't see: the tests run, because they no longer depend on git"
podman exec -w /w/new1016 -e QUBES_TEST_SKIP_DEP=1 -e PYTHONPATH=$PP $C ./run-tests -q -p no:cacheprovider qubes/tests/rpc_getdate.py 2>&1 | grep -E 'passed|failed|skipped' | cut -c1-120
rm -rf $S/wt/new1016/.coverage $S/wt/new1016/test-packages/qubes.egg-info
echo
echo "# Where the tests take the two scripts from, and when they are skipped. \$ python3 -m unittest -v <tests>, from the directory named in each line"
echo "--- the clone's tests, run from inside another git checkout (qubes-core-qrexec): they run and load the clone's own scripts"
u /opt/qubes-core-qrexec /w/c1016:/w/c1016/$PP qubes.tests.rpc_getdate
podman exec $C sh -c 'rm -rf /var/tmp/inst1016 && mkdir -p /var/tmp/inst1016 && cp -r /w/c1016/qubes /var/tmp/inst1016/qubes && find /var/tmp/inst1016 -name __pycache__ -exec rm -rf {} +'
echo "--- a copy of only the qubes/ package directory, as the installed package has it, run from / (not a git checkout): skipped"
u / /var/tmp/inst1016:/w/c1016/$PP qubes.tests.rpc_getdate
echo "--- the same copy, run from inside a git checkout: skipped as well"
u /opt/qubes-core-qrexec /var/tmp/inst1016:/w/c1016/$PP qubes.tests.rpc_getdate
podman exec $C rm -rf /var/tmp/inst1016
find $W -name __pycache__ -path '*qubes-rpc*' -exec rm -rf {} + 2>/dev/null; cd $W && git status --short | wc -l
echo "ARMS-DONE"
