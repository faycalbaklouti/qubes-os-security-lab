#!/bin/sh
# kernel-reinstall.sh <label>: the issue's trigger, a dom0 kernel reinstall through qubes-dom0-update in an 80x24 pty.
cd /root/aem-grub-test || exit 1
L=${1:?label}
K=$(rpm -q --qf '%{NAME}-%{VERSION}-%{RELEASE}\n' kernel | sort -V | tail -n 1)
echo "label=$L dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) start=$(date -u +%FT%TZ)"
rpm -q anti-evil-maid grub2-tools; sha256sum /etc/grub.d/19_linux_xen_tboot
echo "$ qubes-dom0-update --enablerepo=qubes-dom0-current-testing --action=reinstall -y $K"
script -q -e -c "stty rows 24 cols 80; qubes-dom0-update --enablerepo=qubes-dom0-current-testing --action=reinstall -y $K" $L-kernel-reinstall.typescript > /dev/null 2>&1
echo "exit status: $?"
echo "deprecation warnings in the terminal stream:"; sh counts.sh $L-kernel-reinstall.typescript
echo "'Generating grub configuration file' lines: $(grep -a -o 'Generating grub configuration file' $L-kernel-reinstall.typescript | wc -l)"
echo "REINSTALL_DONE $L $(date -u +%FT%TZ)"
