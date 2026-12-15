#!/bin/bash
cd /root/u18/ca
cp -p qubes/ext/pci.py qubes/ext/pci.py.fixed
echo "### unit tests BEFORE (main's original pci.py, new tests) $(date -u +%FT%TZ)"
cp -p pci.py.orig qubes/ext/pci.py
python3 -m unittest qubes.tests.devices_pci 2>&1 | grep -E '^(FAIL|ERROR|OK|FAILED|Ran)|AssertionError|Error:' | head -20
echo "### unit tests AFTER (fixed pci.py) $(date -u +%FT%TZ)"
cp -p qubes/ext/pci.py.fixed qubes/ext/pci.py
python3 -m unittest -v qubes.tests.devices_pci 2>&1 | tail -45
sha256sum pci.py.orig qubes/ext/pci.py
