#!/bin/bash
## usage (dom0): swap.sh QUBE DEB  -- install a whonix-firewall build in the running qube with dpkg and restart the service
set -u
vm=$1
deb=$2
echo "##### [$(date -u +%FT%T.%3NZ)] install $(basename "$deb") (sha256 $(sha256sum "$deb" | cut -c1-16)) in the running $vm, restart whonix-firewall"
qvm-run --no-gui -p -u root "$vm" 'cat > /tmp/wf.deb' < "$deb"
qvm-run --no-gui -p -u root "$vm" 'dpkg -i /tmp/wf.deb > /tmp/dpkg.log 2>&1; echo "dpkg -i exit $?"; dpkg-query -W -f="\${Package} \${Version}\n" whonix-firewall; sha256sum /usr/libexec/whonix-firewall/enable-firewall /usr/bin/whonix-workstation-firewall; dpkg --verify whonix-firewall && echo "dpkg --verify clean"; systemctl restart whonix-firewall; echo "systemctl restart whonix-firewall: exit $?, $(systemctl is-active whonix-firewall)"' < /dev/null 2>&1
