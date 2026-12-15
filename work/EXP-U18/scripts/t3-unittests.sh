#!/bin/bash
cd /root/u18/ca
for l in $(find tests-data -type l); do t=$(readlink "$l"); case "$t" in ca/*) ln -sfn "${t#ca/}" "$l";; esac; done
echo "symlink targets still prefixed with ca/: $(find tests-data -type l -lname 'ca/*' | wc -l)"
sel(){ grep -E '^(FAIL|ERROR):|^(OK|FAILED)|^Ran' ; }
echo "### A: pristine upstream main (original pci.py + original tests) $(date -u +%FT%TZ)"
cp -p pci.py.orig qubes/ext/pci.py; cp -p devices_pci.py.orig qubes/tests/devices_pci.py
python3 -m unittest qubes.tests.devices_pci 2>&1 | sel
echo "### B: pre-fix (original pci.py + new tests)"
cp -p devices_pci.py.new qubes/tests/devices_pci.py
python3 -m unittest qubes.tests.devices_pci > /tmp/u18-B.txt 2>&1; sel < /tmp/u18-B.txt
grep -A30 '^FAIL: .*test_02[03]' /tmp/u18-B.txt | grep -E '^FAIL|Error|already|assert' | head -12
echo "### C: post-fix (fixed pci.py + new tests)"
cp -p qubes/ext/pci.py.fixed qubes/ext/pci.py
python3 -m unittest -v qubes.tests.devices_pci 2>&1 | grep -E ' \.\.\. |^(OK|FAILED)|^Ran' | grep -E 'test_02|^OK|^FAILED|^Ran'
sha256sum pci.py.orig qubes/ext/pci.py devices_pci.py.orig qubes/tests/devices_pci.py
