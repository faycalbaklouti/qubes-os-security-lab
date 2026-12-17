#!/bin/bash
# IF10-6829-REWORK: after the dom0 reboot into the security-testing kernel, record versions and re-apply the lab-only settings
. /root/completion-20261212/IF10-6829-REWORK/scripts/common.sh
L=$D/logs; mkdir -p $L
exec > >(tee -a $L/02-after-reboot.log) 2>&1
header 02-after-reboot
rpm -q kernel kernel-qubes-vm qubes-core-dom0-linux
echo "lab only: TX scatter-gather off on sys-net eth0 (nested-lab workaround from the lab README: forwarded HTTPS is lost with it on)"
qvm-run -p -u root sys-net 'ethtool -K eth0 sg off; ethtool -k eth0 | grep -E "^scatter-gather:"'
echo "lab only: stop the qubes the tests don't need, to free memory"
qvm-shutdown --wait --timeout 180 sys-usb sys-whonix
echo "sys-firewall http=$(qvm-run -p sys-firewall 'curl -s -m 8 -o /dev/null -w %{http_code} http://<public-ip>/') https=$(qvm-run -p sys-firewall 'curl -s -m 15 -o /dev/null -w %{http_code} https://yum.qubes-os.org/r4.3/current/host/fc41/repodata/repomd.xml')"
xl list
echo "== 02-after-reboot end $(date -u +%FT%TZ)"
