#!/bin/bash
# Control for the choice of the line: the same branch with the raw resolved target
# ({target}) instead of the entry's name ({target_info['name']}).
set -u
exec 2>&1
cp -a /trees/fixed /home/tester/variant && chown -R tester:tester /home/tester/variant
cd /home/tester/variant
git config --global --add safe.directory '*'
echo "tree before the variant: commit $(git log -1 --format=%H), tree $(git rev-parse 'HEAD^{tree}')"
sed -i "849s/{target_info\['name'\]}/{target}/" qrexec/policy/parser.py
echo "--- variant line"
git diff -U0 -- qrexec/policy/parser.py | grep -E '^[-+] '
su tester -c "cd /home/tester/variant && python3 -m pytest -o 'python_files=*.py' -v qrexec/tests/policy/parser.py -k 'test_135 or test_136'" > /tmp/variant.log 2>&1
echo "exit code $?"
grep -E '(PASSED|FAILED)( |$)|^[-+?] *service=|^=+ .*(passed|failed)' /tmp/variant.log
echo "VARIANT_DONE"
