#!/bin/bash
# The commands of qubes-manager's .gitlab-ci.yml jobs checks:pylint, checks:tests and checks:screenshots.
job="$1"
echo "### tree: $(pwd)  date: $(date -u +%FT%TZ)"
rpm -q python3 python3-pyqt6 qt6-qtbase python3-pytest python3-pytest-qt | tr '\n' ' '; echo; pip3 list 2>/dev/null | grep -i -E "^(pylint|astroid|qasync|coverage) " | tr '\n' ' '; echo
case "$job" in
pylint)
    echo "### checks:pylint: PYTHONPATH=~/core-admin-client python3 -m pylint qubesmanager"
    PYTHONPATH=$HOME/core-admin-client python3 -m pylint --output-format=text qubesmanager > /out/pylint.log 2>&1
    echo "pylint exit: $?"
    grep -v -E "^$" /out/pylint.log | tail -12
    ;;
tests)
    echo "### checks:tests: make ui; make res; PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run ./run-tests.sh; coverage report"
    PYTHONPATH=$HOME/core-admin-client:$HOME/manager:. xvfb-run -a ./run-tests.sh > /out/tests.log 2>&1
    echo "run-tests exit: $?"
    grep -E " (PASSED|FAILED|ERROR|SKIPPED|XFAIL|XPASS)" /out/tests.log | sed -E 's/ +\[ *[0-9]+%\]$//' | sort > /out/results.txt
    echo "result lines: $(wc -l < /out/results.txt), passed: $(grep -c ' PASSED' /out/results.txt), failed: $(grep -c -E ' (FAILED|ERROR)' /out/results.txt)"
    grep -E " (FAILED|ERROR)" /out/results.txt | head -40
    tail -3 /out/tests.log
    python3 -m coverage report > /out/coverage.txt 2>&1
    grep -E "Name|/backup.py|/restore.py|/utils.py|qvm_template_gui|TOTAL" /out/coverage.txt
    ;;
screenshots)
    echo "### checks:screenshots: python3 -m pytest -vv qubesmanager/tests/test_screenshots.py"
    SCREENSHOT_DIR=/tmp/shots PYTHONPATH=$HOME/core-admin-client:$HOME/manager:. xvfb-run -a python3 -m pytest -vv -p no:cacheprovider qubesmanager/tests/test_screenshots.py > /out/screenshots.log 2>&1
    echo "screenshots exit: $?"
    tail -3 /out/screenshots.log; ls /tmp/shots 2>/dev/null | wc -l | sed 's/^/screenshot files: /'
    ;;
esac
