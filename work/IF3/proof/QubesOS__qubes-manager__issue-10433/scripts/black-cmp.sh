#!/bin/bash
set -u
rm -rf /tmp/qm && git clone -q /w/qubes-manager /tmp/qm && cd /tmp/qm
for ref in origin/main fix/10996-clear-threads; do
  git checkout -q $ref
  python3 -m black -l88 --diff -q qubesmanager/settings.py qubesmanager/tests/test_vm_settings.py > /tmp/black-$(echo $ref | tr / _).diff 2>/dev/null
  echo "$ref: black would change $(grep -c '^[-+][^-+]' /tmp/black-$(echo $ref | tr / _).diff) lines"
done
echo "## hunks that differ between main and the fix branch (expect none from our lines):"
diff <(grep '^[-+][^-+]' /tmp/black-origin_main.diff) <(grep '^[-+][^-+]' /tmp/black-fix_10996-clear-threads.diff) && echo "(identical: the fix adds no black findings)"
