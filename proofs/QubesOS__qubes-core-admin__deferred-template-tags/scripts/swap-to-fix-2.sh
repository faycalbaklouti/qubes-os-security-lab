#!/bin/bash
D=/root/deferred-template-test
t() { printf '$ %s\n' "$1"; bash -c "$1" 2>&1; local rc=$?; [ $rc -eq 0 ] || echo "[exit status $rc]"; }
echo "==== package change (for the section G repeat): install the patched package (main fb2b66d8 plus the fix)"
echo "dom0 boot_id $(cat /proc/sys/kernel/random/boot_id), $(date -u +%FT%TZ)"
t "qvm-ls --raw-data --fields NAME,STATE | grep -v Halted"
t "rpm -q qubes-core-dom0"
t "sha256sum /root/deferred-template-test/qubes-core-dom0-4.4.1-1.fix.fc41.noarch.rpm"
t "rpm -Uvh --oldpackage --replacepkgs /root/deferred-template-test/qubes-core-dom0-4.4.1-1.fix.fc41.noarch.rpm"
t "systemctl restart qubesd; systemctl is-active qubesd"
for i in $(seq 1 60); do qvm-ls --raw-data --fields NAME dom0 >/dev/null 2>&1 && break; sleep 1; done
t "rpm -q qubes-core-dom0"
t "cd /usr/lib/python3.13/site-packages && sha256sum qubes/vm/appvm.py qubes/vm/dispvm.py"
t "rpm -V qubes-core-dom0"
t "qvm-ls --raw-data --fields NAME,STATE | grep -v Halted"
