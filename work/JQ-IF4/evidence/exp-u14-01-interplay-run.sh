#!/bin/bash
# judge JQ-IF4: does the IF4 #10896 fix conflict with EXP-U14-01? (inside fedora:41 container)
set -u
echo "=== START $(date -u +%FT%TZ)"
dnf install -y -q git python3-gobject gtk3 python3-pytest gtksourceview4 xorg-x11-server-Xvfb xorg-x11-xauth \
  python3-pip python3-pyyaml python3-pytest-asyncio python3-ansible-runner >/dev/null 2>&1 || echo "DNF_FAILED"
pip3 install -q pyinotify gbulb >/dev/null 2>&1 || echo "PIP_FAILED"
cd /work || exit 9
rm -rf dlm cac qrexec
git clone -q --depth 1 https://github.com/QubesOS/qubes-desktop-linux-manager dlm
git clone -q --depth 1 https://github.com/QubesOS/qubes-core-admin-client cac
git clone -q --depth 1 https://github.com/QubesOS/qubes-core-qrexec qrexec
cd dlm || exit 9
git config user.email t@t; git config user.name t
echo "=== dlm main: $(git log -1 --format='%H')"
export PYTHONPATH=/work/cac:/work/qrexec
PYT="xvfb-run -a python3 -m pytest -p no:cacheprovider -q"
T="qubes_config/tests/test_device_attachments.py qubes_config/tests/test_exp_u14_01_device_attachments.py"
echo "=== order 1: IF4 first, then EXP-U14-01 on top"
git apply /work/if4.patch && echo "IF4 applied"
git apply --check /work/exp.patch && git apply /work/exp.patch && echo "EXP-U14-01 applied on top"
git add -A; T1=$(git write-tree); git reset -q --hard
echo "=== order 2: EXP-U14-01 first, then IF4 on top"
git apply /work/exp.patch && echo "EXP-U14-01 applied"
git apply --check /work/if4.patch && git apply /work/if4.patch && echo "IF4 applied on top"
git add -A; T2=$(git write-tree)
echo "combined tree order1=$T1 order2=$T2"
[ "$T1" = "$T2" ] && echo "SAME_COMBINED_TREE" || echo "DIFFERENT_TREES"
echo "=== both applied: upstream tests + IF4's 2 new tests + EXP-U14-01's 5 PoC tests"
cp /work/test_exp_u14_01_device_attachments.py qubes_config/tests/
$PYT $T 2>&1 | grep -E "^(FAILED|ERROR)|[0-9]+ (passed|failed)" | head -20
rm -f qubes_config/tests/test_exp_u14_01_device_attachments.py
git reset -q --hard
echo "=== IF4 only: the EXP-U14-01 PoC tests should still fail (separate bug)"
git apply /work/if4.patch
cp /work/test_exp_u14_01_device_attachments.py qubes_config/tests/
$PYT $T 2>&1 | grep -E "^(FAILED|ERROR)|[0-9]+ (passed|failed)" | head -20
rm -f qubes_config/tests/test_exp_u14_01_device_attachments.py
git reset -q --hard
echo "=== EXP-U14-01 only: IF4's 2 new tests should still fail (separate bug)"
git apply /work/exp.patch
git apply --include='qubes_config/tests/*' /work/if4.patch
cp /work/test_exp_u14_01_device_attachments.py qubes_config/tests/
$PYT $T 2>&1 | grep -E "^(FAILED|ERROR)|[0-9]+ (passed|failed)" | head -20
echo "=== DONE $(date -u +%FT%TZ)"
