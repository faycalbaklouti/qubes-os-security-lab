#!/bin/bash
cd /root/u18/ca
echo "### G: pristine upstream main (original pci.py, template, tests) $(date -u +%FT%TZ)"
cp -p pci.py.orig qubes/ext/pci.py; cp -p pci.xml.orig templates/libvirt/devices/pci.xml; cp -p qubesvm.py.orig qubes/tests/vm/qubesvm.py; cp -p devices_pci.py.orig qubes/tests/devices_pci.py
timeout 900 python3 -m unittest qubes.tests.vm.qubesvm 2>&1 | grep -E '^(FAIL|ERROR):|^(OK|FAILED)|^Ran'
python3 -m unittest qubes.tests.vm.qubesvm.TC_90_QubesVM.test_620_qdb_standalone 2>&1 | grep -E 'Error|error' | tail -2
python3 -m unittest qubes.tests.vm.qubesvm.TC_90_QubesVM.test_251_kernel_invalid 2>&1 | grep -E 'Error|assert' | tail -2
echo "### restore the fixed tree"
cp -p qubes/ext/pci.py.fixed qubes/ext/pci.py; cp -p pci.xml.c2 templates/libvirt/devices/pci.xml; cp -p qubesvm.py.c2 qubes/tests/vm/qubesvm.py; cp -p devices_pci.py.c2 qubes/tests/devices_pci.py
