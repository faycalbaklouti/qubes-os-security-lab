#!/bin/bash
set -u
exec 2>&1
OUT=/out
SEL=$1
head -2 /etc/os-release; id
PATH=$PATH:$HOME/.local/bin
for t in main testsonly fixed; do cp -a /trees/$t ~/$t; done
echo "python $(python3 --version) | $(python3 -m pytest --version) | vchan-socket $(pkg-config --modversion vchan-socket)"
for t in main testsonly fixed; do
    cd ~/$t
    echo "$t: commit $(git log -1 --format='%H'), tree $(git rev-parse 'HEAD^{tree}'), changed files: [$(git status --short | tr '\n' ' ')]"
done

echo "################ policy tests (qrexec/tests/policy) on the three trees"
for t in main testsonly fixed; do
    cd ~/$t
    python3 -m pytest -o 'python_files=*.py' qrexec/tests/policy > $OUT/policy-tests-$t.log 2>&1
    echo "$t: exit code $?, $(tail -n 1 $OUT/policy-tests-$t.log)"
done

echo "################ the new tests, three runs (-k '$SEL')"
cd ~/testsonly
echo "--- run 1: main plus the new tests, parser.py unchanged"
python3 -m pytest -o 'python_files=*.py' -v qrexec/tests/policy/parser.py -k "$SEL" > $OUT/new-tests-run1-baseline.log 2>&1
echo "exit code $?"; grep -E '(PASSED|FAILED)( |$)|^[-+?] *service=|^=+ .*(passed|failed)' $OUT/new-tests-run1-baseline.log | head -30
cd ~/fixed
echo "--- run 2: the commit"
python3 -m pytest -o 'python_files=*.py' -v qrexec/tests/policy/parser.py -k "$SEL" > $OUT/new-tests-run2-fixed.log 2>&1
echo "exit code $?"; grep -E '(PASSED|FAILED)( |$)|^=+ .*(passed|failed)' $OUT/new-tests-run2-fixed.log | tail -n 8
echo "--- run 3: the commit with the parser change reverted (git checkout HEAD~1 -- qrexec/policy/parser.py)"
git checkout -q HEAD~1 -- qrexec/policy/parser.py
python3 -m pytest -o 'python_files=*.py' -v qrexec/tests/policy/parser.py -k "$SEL" > $OUT/new-tests-run3-reverted.log 2>&1
echo "exit code $?"; grep -E '(PASSED|FAILED)( |$)|^[-+?] *service=|^=+ .*(passed|failed)' $OUT/new-tests-run3-reverted.log | head -30
git checkout -q HEAD -- qrexec/policy/parser.py
echo "tree clean again: [$(git status --short)]"
echo "CI_FAST_DONE"

echo "################ full xvfb-run ./run-tests, as the checks:tests job runs it"
for t in main fixed; do
    cd ~/$t
    timeout 1500 xvfb-run ./run-tests > $OUT/run-tests-$t.log 2>&1
    echo "$t: exit code $?, $(grep -E '^=+ .*(passed|failed|error)' $OUT/run-tests-$t.log | tail -n 1)"
    grep -E '^(FAILED|ERROR) ' $OUT/run-tests-$t.log | sed 's/ - .*//' | sort > $OUT/run-tests-$t.failed
    env TERM=dumb ./run-vim-tests > $OUT/run-vim-tests-$t.log 2>&1
    echo "$t: env TERM=dumb ./run-vim-tests exit code $?"
done
if diff $OUT/run-tests-main.failed $OUT/run-tests-fixed.failed > /dev/null; then
    echo "same failing tests on main and fixed: $(wc -l < $OUT/run-tests-main.failed)"
    sed 's/::test_.*//' $OUT/run-tests-main.failed | sort | uniq -c
else
    echo "failing tests differ:"; diff $OUT/run-tests-main.failed $OUT/run-tests-fixed.failed | head -20
fi
echo "CI_INNER_DONE"
