#!/bin/sh
# dom0 driver for finding 02 (aws3 lab)
D=/root/e2e/exp-u12-ver
V=e2e-u12v-pdf
echo "=== dom0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id); $(rpm -q qubes-core-dom0); default_dispvm=$(qubes-prefs default_dispvm)"
qvm-kill $V 2>/dev/null; qvm-remove -f $V >/dev/null 2>&1
qvm-create -t fedora-44-xfce -l red --property netvm= --property memory=500 --property maxmem=0 $V || exit 1
qvm-prefs $V default_dispvm default-dvm; qvm-start $V || exit 1
for r in main fix; do qvm-run -q --pass-io -u root $V "cat > /tmp/pdfc-$r.rpm" < $D/qubes-pdf-converter-2.2.2-1.u12v$r.fc44.noarch.rpm; done
qvm-run -q --pass-io -u user $V 'cat > /tmp/f02_guest.sh' < $D/f02_guest.sh
qvm-run --pass-io -u user $V 'bash /tmp/f02_guest.sh before-shipped-2.2.1'
qvm-run --pass-io -u root $V 'rpm -Uvh --force /tmp/pdfc-main.rpm >/dev/null 2>&1; rpm -V qubes-pdf-converter && echo rpm-V-clean'
qvm-run --pass-io -u user $V 'bash /tmp/f02_guest.sh before-main-2.2.2'
qvm-run --pass-io -u root $V 'rpm -Uvh --force /tmp/pdfc-fix.rpm >/dev/null 2>&1; rpm -V qubes-pdf-converter && echo rpm-V-clean'
qvm-run --pass-io -u user $V 'bash /tmp/f02_guest.sh after-fix-2.2.2'
qvm-kill $V; qvm-remove -f $V >/dev/null 2>&1
echo "cleanup: $(qvm-ls --raw-list | grep -c e2e-u12v-pdf) left; disposables: $(qvm-ls --raw-data --fields name,class | grep -c DispVM)"
