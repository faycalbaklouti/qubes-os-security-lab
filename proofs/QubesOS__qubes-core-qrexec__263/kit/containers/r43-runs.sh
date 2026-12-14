#!/bin/bash
set -u
cd /home/tester/src
git config --global --add safe.directory '*'
SEL='test_135 or test_136'
run() { python3 -m pytest -o 'python_files=*.py' -v qrexec/tests/policy_parser.py -k "$SEL" 2>&1 | grep -E '(PASSED|FAILED)( |$)|^[-+] *service=|^=+ .*(passed|failed)'; }
echo "tree: commit $(git log -1 --format=%H), tree $(git rev-parse 'HEAD^{tree}'), parent $(git describe --tags HEAD~1)"
echo "python $(python3 --version) | $(python3 -m pytest --version)"
echo "--- run 1: v4.3.15 plus only the two new tests (git checkout HEAD~1 -- qrexec/policy/parser.py)"
git checkout -q HEAD~1 -- qrexec/policy/parser.py; run
echo "--- run 2: the backport commit"
git checkout -q HEAD -- qrexec/policy/parser.py; run
echo "--- run 3: the commit with the parser change reverted again"
git checkout -q HEAD~1 -- qrexec/policy/parser.py; run
git checkout -q HEAD -- qrexec/policy/parser.py
echo "tree clean again: [$(git status --short)]"
echo "--- all policy parser tests on the backport commit"
python3 -m pytest -o 'python_files=*.py' qrexec/tests/policy_parser.py 2>&1 | tail -n 1
