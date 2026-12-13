#!/bin/bash
cd /root/u18/ca
cp -p qubes/tests/devices_pci.py devices_pci.py.new
sel(){ grep -E '^(FAIL|ERROR):|^(OK|FAILED)|^Ran' ; }
echo "### A: pristine upstream main (original pci.py + original tests) $(date -u +%FT%TZ)"
cp -p pci.py.orig qubes/ext/pci.py; cp -p devices_pci.py.orig qubes/tests/devices_pci.py
python3 -m unittest qubes.tests.devices_pci 2>&1 | sel
echo "### B: pre-fix (original pci.py + new tests)"
cp -p devices_pci.py.new qubes/tests/devices_pci.py
python3 -m unittest qubes.tests.devices_pci 2>&1 | sel
python3 -m unittest qubes.tests.devices_pci.TC_10_PCI.test_020_pre_detach_pci_executes_service qubes.tests.devices_pci.TC_10_PCI.test_023_pre_detach_pci_no_pciback_record 2>&1 | grep -E 'Error|assert|^FAIL|^OK|^Ran' | head -12
echo "### C: post-fix (fixed pci.py + new tests)"
cp -p qubes/ext/pci.py.fixed qubes/ext/pci.py
python3 -m unittest qubes.tests.devices_pci 2>&1 | sel
python3 -m unittest -v qubes.tests.devices_pci.TC_10_PCI 2>&1 | grep -E 'test_02[0-3]|^Ran|^OK|^FAILED'
echo "### the 4 baseline failures: sysfs fixture symlinks intact?"; ls -la tests-data/sysfs/sys/bus/pci/devices | head -5; find tests-data -type l | wc -l
sha256sum pci.py.orig qubes/ext/pci.py devices_pci.py.orig qubes/tests/devices_pci.py
