#!/bin/bash
rm -rf /tmp/src && git clone -q /w/src/qubes-manager /tmp/src && cd /tmp/src && git checkout -q u14ver/main
export PYTHONPATH=/root/cac-main:/root/qrexec:/tmp/src
make ui res translations >/dev/null 2>&1 || make ui res >/dev/null 2>&1
cp /w/lane-tests/test_exp_u14_02_*.py qubesmanager/tests/
xvfb-run -a python3 -m pytest -q -p no:cacheprovider "qubesmanager/tests/test_exp_u14_02_strict_reset_pci.py::test_false_string_not_treated_as_no_strict_reset_and_apply_syncs_state" 2>&1 | grep -B30 "^E " | tail -45
