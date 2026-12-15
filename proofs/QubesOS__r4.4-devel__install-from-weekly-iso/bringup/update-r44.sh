#!/bin/bash
# r44-audit: bring the R4.4 devel lab dom0 to the newest rdevel/current-testing builds (stdin is not a terminal: no restart prompt).
L=/root/completion-20261212/r44-audit
exec > $L/update.log 2>&1 < /dev/null
echo "== $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id) updatevm $(qubes-prefs updatevm)"
rpm -qa --qf '%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH}\n' | sort > $L/rpm-before-update.txt
qubes-dom0-update -y --enablerepo=qubes-dom0-current-testing openssh-server; echo "== openssh-server rc=$? $(date -u +%T)"
qubes-dom0-update -y --enablerepo=qubes-dom0-current-testing; echo "== full update rc=$? $(date -u +%T)"
rpm -qa --qf '%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH}\n' | sort > $L/rpm-after-update.txt
diff $L/rpm-before-update.txt $L/rpm-after-update.txt | grep -c '^>' | sed 's/^/packages changed or added: /'
rpm -q qubes-release xen-hypervisor xen-runtime kernel qubes-core-dom0 qubes-core-dom0-linux qubes-core-qrexec-dom0 qubes-gui-daemon python3-qubesadmin qubes-usb-proxy-dom0 qubes-db-dom0 openssh-server
echo "UPDATE_DONE $(date -u +%FT%TZ)"
