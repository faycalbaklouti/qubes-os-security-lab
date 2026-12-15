#!/bin/bash
say(){ echo; echo "### $(date -u +%H:%M:%S) $*"; }
. /root/u18/env.sh
say "restore shipped pci.py and pci.xml, re-enable the lab's openQA stub entry point"
cp -p /root/u18/pci.py.rpm-orig /usr/lib/python3.13/site-packages/qubes/ext/pci.py
cp -p /root/u18/pci.xml.rpm-orig /usr/share/qubes/templates/libvirt/devices/pci.xml
EP=/usr/local/lib/python3.13/site-packages/qubesteststub-1.0-py3.13.egg-info/entry_points.txt
cp -p $EP.u18-orig $EP && rm -f $EP.u18-orig; grep -c qubestestdefaultpv $EP | sed 's/^/stub entry point lines: /'
systemctl restart qubesd; sleep 4; echo "qubesd $(systemctl is-active qubesd)"
echo "pci.py $(sha256sum < /usr/lib/python3.13/site-packages/qubes/ext/pci.py | cut -c1-16) pci.xml $(sha256sum < /usr/share/qubes/templates/libvirt/devices/pci.xml | cut -c1-16)"
say "rpm -V qubes-core-dom0 (bytecode caches are rebuilt by python and differ from the RPM; they were already listed before this lane's changes)"
rpm -V qubes-core-dom0 | grep -v '__pycache__' ; echo "(non-pycache entries above; empty = clean)"
rpm -V qubes-core-dom0 | grep -c '__pycache__' | sed 's/^/pycache entries: /'
say "sanity: qvm-pci list, qubes running"
qvm-pci list | grep -E '00_0[3-6]'; qvm-ls --raw-data --fields NAME,STATE | grep -E 'sys-net|e2e-u18'
