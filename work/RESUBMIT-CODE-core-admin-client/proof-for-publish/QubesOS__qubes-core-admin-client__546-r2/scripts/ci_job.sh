#!/bin/bash
# Runs inside the CI image as gitlab-runner: the commands of checks:tests and
# checks:pylint from .gitlab-ci.yml, on one commit.
set -u
REF=$1
cp -a /mnt/src ~/src && cd ~/src || exit 1
git config --global --add safe.directory "$PWD"
pip3 install --quiet --group=dev --group=build . > /tmp/pip.log 2>&1 || { echo "pip install failed"; tail -5 /tmp/pip.log; exit 1; }
git checkout -q "$REF"
echo "### $(id -un) in $(. /etc/os-release; echo "$PRETTY_NAME"), python $(python3 -c 'import platform; print(platform.python_version())'), pylint $(pylint --version 2>/dev/null | head -1 | awk '{print $2}'), $(date -u +%FT%TZ)"
echo "### $(git log --oneline -1)"
export PATH="$HOME/.local/bin:$PATH"
echo "\$ python3 -m build --no-isolation"
python3 -m build --no-isolation > build.log 2>&1; echo "exit status: $?"; tail -2 build.log
echo "\$ ENABLE_SLOW_TESTS=1 USER=gitlab-runner xvfb-run ./run-tests"
ENABLE_SLOW_TESTS=1 USER=gitlab-runner xvfb-run ./run-tests > tests.log 2>&1; echo "exit status: $?"
grep -E '^(FAIL|ERROR):' tests.log | sort
grep -E '^Ran [0-9]+ tests|^OK|^FAILED' tests.log
echo "\$ PYTHONPATH=test-packages pylint --extension-pkg-whitelist=rpm,lxml qubesadmin"
PYTHONPATH=test-packages pylint --extension-pkg-whitelist=rpm,lxml qubesadmin > pylint.log 2>&1; echo "exit status: $?"
grep -E '^qubesadmin/' pylint.log | head -40
grep -E 'rated at' pylint.log
cp tests.log /mnt/out/tests-${REF:0:7}.log
cp pylint.log /mnt/out/pylint-${REF:0:7}.log
