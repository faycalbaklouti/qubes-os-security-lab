#!/bin/bash
# EXP-U23 finding 01: three-arm unit test of the qubes-core-admin fix on aws3 (build/test host, not the lab)
set -u
cd /srv/e2e/u23/unit/qubes-core-admin || exit 1
echo "=== unit run $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(python3 --version 2>&1) pytest=$(python3 -m pytest --version 2>&1 | head -1)"
git checkout -q -- test-packages qubes/ext/backup_restore.py qubes/tests/__init__.py
git log -1 --format='base: qubes-core-admin %H %cd %s'
(cd ../qubes-core-qrexec && git log -1 --format='sibling: qubes-core-qrexec %h %cd')
cp ../ext_backup_restore.py qubes/tests/ext_backup_restore.py
python3 - <<'PY'
p = "qubes/tests/__init__.py"
s = open(p).read()
old = '        "qubes.tests.ext_audio",' + chr(10)
assert old in s
if '"qubes.tests.ext_backup_restore"' not in s:
    s = s.replace(old, old + '        "qubes.tests.ext_backup_restore",' + chr(10), 1)
open(p, "w").write(s)
PY
python3 setup.py -q egg_info --egg-base test-packages >/dev/null 2>&1
run() { PYTHONPATH=test-packages:../qubes-core-qrexec QUBES_TEST=1 timeout 1200 python3 -m pytest -q -p no:cacheprovider -rf "$@" 2>&1; }
echo; echo "=== ARM 1, stock qubes/ext/backup_restore.py from main + the new test"
git checkout -q -- qubes/ext/backup_restore.py
run qubes/tests/ext_backup_restore.py | grep -E "^(FAILED|ERROR)|passed|failed|not raised" | head
run qubes/tests/api_admin.py qubes/tests/ext_admin.py qubes/tests/ext_gui.py qubes/tests/ext_audio.py | grep -E "^FAILED" | sed 's/ - .*//' | sort > /tmp/u23-fail-stock.txt
echo "stock: $(wc -l < /tmp/u23-fail-stock.txt) failing tests in api_admin/ext_admin/ext_gui/ext_audio (environment, see list)"
echo; echo "=== ARM 2, with the fix"
cp ../backup_restore.py.patched qubes/ext/backup_restore.py
run qubes/tests/ext_backup_restore.py | grep -E "^(FAILED|ERROR)|passed|failed" | head
run qubes/tests/api_admin.py qubes/tests/ext_admin.py qubes/tests/ext_gui.py qubes/tests/ext_audio.py | tee /tmp/u23-reg-fixed.txt | tail -1
grep -E "^FAILED" /tmp/u23-reg-fixed.txt | sed 's/ - .*//' | sort > /tmp/u23-fail-fixed.txt
echo "fixed: $(wc -l < /tmp/u23-fail-fixed.txt) failing; difference from stock (empty = no new failure):"
diff /tmp/u23-fail-stock.txt /tmp/u23-fail-fixed.txt && echo "(no difference)"
echo; echo "=== ARM 3, fix reverted again"
git checkout -q -- qubes/ext/backup_restore.py
run qubes/tests/ext_backup_restore.py | grep -E "^(FAILED|ERROR)|passed|failed" | head
cp ../backup_restore.py.patched qubes/ext/backup_restore.py
echo; echo "=== the pre-existing failures (same on stock and fixed), first lines:"
head -40 /tmp/u23-fail-stock.txt
grep -m3 -E "test_notes_set|LIBQUBES|libqubes" /tmp/u23-reg-fixed.txt
rm -f /tmp/u23-fail-stock.txt /tmp/u23-fail-fixed.txt /tmp/u23-reg-fixed.txt
git diff --stat
echo "=== unit run end $(date -u +%FT%TZ)"
