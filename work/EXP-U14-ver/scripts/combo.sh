#!/bin/bash
cd /w/conflict && git checkout -q orderA
export PYTHONPATH=/root/cac-main:/root/qrexec:/w/conflict
echo "## combined tree $(git log -1 --format='%h %s' | cut -c1-80) (10896 patch + EXP-U14-ver commits on main)"
xvfb-run -a dbus-run-session -- python3 -m pytest -q -p no:cacheprovider qubes_config/tests/test_device_attachments.py 2>&1 | tail -2
