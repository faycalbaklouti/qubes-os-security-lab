#!/bin/bash
# judge JQ-IF4: rerun qubes-desktop-linux-manager unit tests for #10896 (inside fedora:41 container)
set -u
echo "=== START $(date -u +%FT%TZ)"
dnf install -y -q git python3-gobject gtk3 python3-pytest gtksourceview4 xorg-x11-server-Xvfb xorg-x11-xauth \
  python3-pip python3-pyyaml python3-pytest-asyncio python3-ansible-runner >/dev/null 2>&1 || echo "DNF_FAILED"
pip3 install -q pyinotify gbulb >/dev/null 2>&1 || echo "PIP_FAILED"
pip3 install -q black==26.5.1 >/dev/null 2>&1 || pip3 install -q black >/dev/null 2>&1
cd /work || exit 9
rm -rf dlm cac qrexec
git clone -q --depth 1 https://github.com/QubesOS/qubes-desktop-linux-manager dlm
git clone -q --depth 1 https://github.com/QubesOS/qubes-core-admin-client cac
git clone -q --depth 1 https://github.com/QubesOS/qubes-core-qrexec qrexec
cd dlm || exit 9
echo "=== dlm main: $(git log -1 --format='%H %s')"
echo "=== core-admin-client: $(git -C /work/cac log -1 --format='%H')"
export PYTHONPATH=/work/cac:/work/qrexec
PYT="xvfb-run -a python3 -m pytest -p no:cacheprovider -q"
echo "=== A: main + the two new tests only (expected: both fail)"
git apply --include='qubes_config/tests/*' /work/fix.patch && git diff --stat
$PYT qubes_config/tests/test_device_attachments.py -k "missing_device_rules_no_false_duplicate or ambiguous_device_protocol_error_fallback" 2>&1 | grep -E "^(FAILED|PASSED|ERROR)|assert|Error|passed|failed" | head -40
git checkout -q -- .
echo "=== B: main + scratch Edit-dialog check (expected: fails on main)"
cp /work/scratch_edit_check.py qubes_config/tests/test_zz_scratch_edit.py
$PYT -s qubes_config/tests/test_zz_scratch_edit.py 2>&1 | grep -E "SCRATCH|^(FAILED|PASSED)|assert|passed|failed" | head -20
rm -f qubes_config/tests/test_zz_scratch_edit.py
echo "=== C: main + full patch (expected: all pass)"
git apply /work/fix.patch && git diff --stat
$PYT qubes_config/tests/test_device_attachments.py 2>&1 | tail -3
cp /work/scratch_edit_check.py qubes_config/tests/test_zz_scratch_edit.py
$PYT -s qubes_config/tests/test_zz_scratch_edit.py 2>&1 | grep -E "SCRATCH|^(FAILED|PASSED)|passed|failed" | head -10
rm -f qubes_config/tests/test_zz_scratch_edit.py
echo "=== D: black --check on the committed files"
python3 -m black --version | head -1
python3 -m black --check --diff qubes_config/global_config/device_attachments.py qubes_config/tests/test_device_attachments.py 2>&1 | tail -40
echo "=== DONE $(date -u +%FT%TZ)"
