#!/bin/sh
# install-rpm.sh <upgrade|downgrade> <rpm> <label>: install a local anti-evil-maid RPM with dnf in an 80x24 pty and count warnings.
cd /root/aem-grub-test || exit 1
A=${1:?action}; RPM=${2:?rpm}; L=${3:?label}
echo "label=$L dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) start=$(date -u +%FT%TZ)"
rpm -qp --qf '%{NAME}-%{VERSION}-%{RELEASE}\n' "$RPM"; sha256sum "$RPM"
echo "$ dnf --disablerepo='*' $A -y $RPM"
script -q -e -c "stty rows 24 cols 80; dnf --disablerepo='*' $A -y $RPM" $L-install.typescript > /dev/null 2>&1
echo "exit status: $?"
rpm -q anti-evil-maid; sha256sum /etc/grub.d/19_linux_xen_tboot; rpm -V anti-evil-maid && echo "rpm -V anti-evil-maid: clean"
echo "deprecation warnings in the terminal stream:"; sh counts.sh $L-install.typescript
echo "INSTALL_DONE $L $(date -u +%FT%TZ)"
