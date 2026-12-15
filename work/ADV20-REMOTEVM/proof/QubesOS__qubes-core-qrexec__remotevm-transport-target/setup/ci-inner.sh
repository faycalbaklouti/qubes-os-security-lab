#!/bin/bash
# Runs inside the Qubes CI image as its default user (gitlab-runner), like the
# repository's own CI: the before_script of .gitlab-ci.yml, then the tests.
#   main        upstream main, untouched
#   testsonly   upstream main plus only the new tests (fix not applied)
#   fixed       upstream main plus the fix commit
set -u
exec 2>&1
OUT=/work/out
head -2 /etc/os-release; id
PATH=$PATH:$HOME/.local/bin
sudo dnf install -y -q python3-pip python3-gobject gtk3 python3-pytest \
    python3-coverage python3-devel pam-devel pandoc gcc git make findutils clang \
    xorg-x11-server-Xvfb python3-pytest-asyncio python3-inotify sequoia-sqv \
    python3-gbulb 2>&1 | tail -n 2
git config --global --add safe.directory '*'
git clone -q https://github.com/QubesOS/qubes-core-vchan-socket ~/qubes-core-vchan-socket
make -s -C ~/qubes-core-vchan-socket all > /dev/null
sudo make -s -C ~/qubes-core-vchan-socket install LIBDIR=/usr/lib64 > /dev/null
for t in main testsonly fixed; do cp -a /work/$t ~/$t; done
pip3 install --user --quiet -r ~/fixed/ci/requirements.txt 2>&1 | tail -n 1
pip3 install --user --quiet black 2>&1 | tail -n 1
echo "python $(python3 --version) | $(python3 -m pytest --version) | $(python3 -m black --version | head -1) | $(python3 -m pylint --version | head -1) | vchan-socket $(pkg-config --modversion vchan-socket)"

echo "################ policy tests (qrexec/tests/policy) on the three trees"
for t in main testsonly fixed; do
    cd ~/$t
    python3 -m pytest -o 'python_files=*.py' qrexec/tests/policy > $OUT/policy-tests-$t.log 2>&1
    rc=$?
    echo "$t ($(git log -1 --format=%h), changed files: $(git status --short | tr '\n' ' ')): exit code $rc, $(tail -n 1 $OUT/policy-tests-$t.log)"
done

echo "################ the three new tests, three arms"
SEL='test_135 or test_136 or test_137'
cd ~/testsonly
echo "--- arm 1: main plus the new tests, fix not applied"
python3 -m pytest -o 'python_files=*.py' qrexec/tests/policy/parser.py -k "$SEL" > $OUT/new-tests-arm1-baseline.log 2>&1
echo "exit code $?"; grep -E '^(FAILED|PASSED)|^[-+?] *service=|passed|failed' $OUT/new-tests-arm1-baseline.log | grep -v '^=.*test session' | head -20
cd ~/fixed
echo "--- arm 2: fix commit"
python3 -m pytest -o 'python_files=*.py' -v qrexec/tests/policy/parser.py -k "$SEL" > $OUT/new-tests-arm2-fixed.log 2>&1
echo "exit code $?"; grep -E 'PASSED|FAILED|passed|failed' $OUT/new-tests-arm2-fixed.log | tail -n 5
echo "--- arm 3: fix commit with the parser change reverted (git checkout HEAD~1 -- qrexec/policy/parser.py)"
git checkout -q HEAD~1 -- qrexec/policy/parser.py
python3 -m pytest -o 'python_files=*.py' qrexec/tests/policy/parser.py -k "$SEL" > $OUT/new-tests-arm3-reverted.log 2>&1
echo "exit code $?"; tail -n 1 $OUT/new-tests-arm3-reverted.log
git checkout -q HEAD -- qrexec/policy/parser.py
echo "tree clean again: [$(git status --short)]"

echo "################ lint on the fix commit"
cd ~/fixed
python3 -m black -l80 --check --diff qrexec/policy/parser.py qrexec/tests/policy/parser.py; echo "black on the two changed files: exit code $?"
python3 -m pylint --rcfile=.pylintrc qrexec/policy/parser.py > $OUT/pylint-fixed.log 2>&1; rc=$?
echo "pylint qrexec/policy/parser.py (fixed): exit code $rc, $(tail -n 2 $OUT/pylint-fixed.log | tr '\n' ' ')"
cd ~/main
python3 -m pylint --rcfile=.pylintrc qrexec/policy/parser.py > $OUT/pylint-main.log 2>&1; rc=$?
echo "pylint qrexec/policy/parser.py (main): exit code $rc, $(tail -n 2 $OUT/pylint-main.log | tr '\n' ' ')"
diff <(sed 's/:[0-9]*:[0-9]*:/:/' $OUT/pylint-main.log | grep -v 'rated at') <(sed 's/:[0-9]*:[0-9]*:/:/' $OUT/pylint-fixed.log | grep -v 'rated at') > /dev/null && echo "pylint messages identical on main and fixed"
echo "CI_FAST_DONE"

echo "################ full ./run-tests, as CI runs it (20 min limit each)"
for t in main fixed; do
    cd ~/$t
    timeout 1200 xvfb-run ./run-tests > $OUT/run-tests-$t.log 2>&1
    rc=$?
    echo "$t: exit code $rc, $(grep -E '^=+ .*(passed|failed|error)' $OUT/run-tests-$t.log | tail -n 1)"
    grep -E '^(FAILED|ERROR) ' $OUT/run-tests-$t.log | sed 's/ - .*//' | sort > $OUT/run-tests-$t.failed
done
diff $OUT/run-tests-main.failed $OUT/run-tests-fixed.failed > /dev/null && echo "same failing tests on main and fixed: $(wc -l < $OUT/run-tests-main.failed)" || { echo "failing tests differ:"; diff $OUT/run-tests-main.failed $OUT/run-tests-fixed.failed | head -20; }
echo "CI_INNER_DONE"
