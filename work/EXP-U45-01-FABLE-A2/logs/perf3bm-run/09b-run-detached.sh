#!/bin/sh
d=/root/e2e/U45A2
rm -f "$d/tests.done" "$d/tests.rc"
sh "$d/08-mgmt-teardown.sh"
echo "TEARDOWN_RC=$?" > "$d/tests.rc"
sh "$d/09-tests.sh"
echo "TESTS_RC=$?" >> "$d/tests.rc"
touch "$d/tests.done"
