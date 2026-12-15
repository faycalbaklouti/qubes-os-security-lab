#!/bin/bash
cd /root/u18/ca
sel(){ grep -E '^(FAIL|ERROR):|^(OK|FAILED)|^Ran' ; }
echo "### A: pristine upstream main (original pci.py + original tests) $(date -u +%FT%TZ)"
cp -p pci.py.orig qubes/ext/pci.py; cp -p devices_pci.py.orig qubes/tests/devices_pci.py
python3 -m unittest qubes.tests.devices_pci 2>&1 | sel
echo "### B: pre-fix (original pci.py + new tests; xenstore mock returns bytes like xen.lowlevel.xs)"
cp -p devices_pci.py.new qubes/tests/devices_pci.py
python3 -m unittest qubes.tests.devices_pci > /tmp/u18-B.txt 2>&1; sel < /tmp/u18-B.txt
grep -A30 '^FAIL: .*test_02[03]' /tmp/u18-B.txt | grep -E '^FAIL|Error' | head -6
echo "### C: post-fix (fixed pci.py + new tests)"
cp -p qubes/ext/pci.py.fixed qubes/ext/pci.py
python3 -m unittest -v qubes.tests.devices_pci 2>&1 | grep -E 'test_02[03]_pre|^OK|^FAILED|^Ran'
python3 -m unittest -v qubes.tests.devices_pci 2>&1 | grep -A1 'test_023' | tail -1
sha256sum pci.py.orig qubes/ext/pci.py devices_pci.py.orig qubes/tests/devices_pci.py
