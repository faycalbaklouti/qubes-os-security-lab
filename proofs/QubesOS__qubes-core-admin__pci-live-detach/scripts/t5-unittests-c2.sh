#!/bin/bash
# EXP-U18 unit tests for commit 2 (explicit xen backend in templates/libvirt/devices/pci.xml)
cd /root/u18/ca
[ -f qubesvm.py.orig ] || cp -p qubes/tests/vm/qubesvm.py qubesvm.py.orig
[ -f pci.xml.orig ] || cp -p templates/libvirt/devices/pci.xml pci.xml.orig
sel(){ grep -E '^(FAIL|ERROR):|^(OK|FAILED)|^Ran' ; }
cp -p qubes/ext/pci.py.fixed qubes/ext/pci.py
echo "### D: commit 1 only (fixed pci.py, original template, commit-1 tests) $(date -u +%FT%TZ)"
cp -p pci.xml.orig templates/libvirt/devices/pci.xml; cp -p qubesvm.py.orig qubes/tests/vm/qubesvm.py; cp -p devices_pci.py.new qubes/tests/devices_pci.py
python3 -m unittest qubes.tests.devices_pci 2>&1 | sel
timeout 900 python3 -m unittest qubes.tests.vm.qubesvm 2>&1 | sel
echo "### E: pre-commit-2 (original template, commit-2 tests)"
cp -p qubesvm.py.c2 qubes/tests/vm/qubesvm.py; cp -p devices_pci.py.c2 qubes/tests/devices_pci.py
python3 -m unittest qubes.tests.devices_pci 2>&1 | sel
timeout 900 python3 -m unittest qubes.tests.vm.qubesvm 2>&1 | sel
echo "### F: post-commit-2 (new template, commit-2 tests)"
cp -p pci.xml.c2 templates/libvirt/devices/pci.xml
python3 -m unittest qubes.tests.devices_pci 2>&1 | sel
timeout 900 python3 -m unittest qubes.tests.vm.qubesvm 2>&1 | sel
sha256sum pci.xml.orig templates/libvirt/devices/pci.xml qubesvm.py.orig qubes/tests/vm/qubesvm.py qubes/tests/devices_pci.py qubes/ext/pci.py
