#!/bin/bash
# One arm of the regression tests: unit-arm.sh <tree name>
echo "### tree: $1   $(rpm -q python3-pyqt6 qt6-qtbase | tr '\n' ' ')  $(date -u +%FT%TZ)"
echo '$ PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run python3 -m pytest -v qubesmanager/tests/test_restore.py qubesmanager/tests/test_backup.py -k shown_as_plain_text'
xvfb-run -a python3 -m pytest -v -p no:cacheprovider qubesmanager/tests/test_restore.py qubesmanager/tests/test_backup.py -k shown_as_plain_text 2>&1
echo "pytest exit: $?"
