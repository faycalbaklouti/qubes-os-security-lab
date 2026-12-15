#!/bin/bash
# EXP-U15-ver: install a whonix-firewall package into the whonix-gateway-18 template, the way an update would.
# usage: tmpl-install.sh LABEL DEB      (run as root in dom0 of the private lab)
set -u
L=$1; DEB=$2
OUT=/root/completion-20261212/EXP-U15-ver/$L; mkdir -p $OUT
cd /root/completion-20261212/EXP-U15-ver
exec > >(tee $OUT/template-install.log) 2>&1
say() { echo; echo "##### [$(date -u +%FT%T.%3NZ)] $*"; }
say "install $(basename $DEB) into the template whonix-gateway-18"
echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id); package file sha256: $(sha256sum $DEB | cut -c1-64)"
qvm-check -q --running anon-whonix && qvm-shutdown --wait anon-whonix < /dev/null
qvm-check -q --running sys-whonix && qvm-shutdown --wait sys-whonix < /dev/null
qvm-start whonix-gateway-18 < /dev/null; echo "template start: exit $?"
qvm-run --no-gui -p -u root whonix-gateway-18 'cat > /root/u15.deb' < $DEB
echo "\$ qvm-run -p -u root whonix-gateway-18 'dpkg -i /root/u15.deb; ...'"
qvm-run --no-gui -p -u root whonix-gateway-18 'echo "before: $(dpkg-query -W -f="\${Package} \${Version}" whonix-firewall) enable-firewall sha256 $(sha256sum /usr/libexec/whonix-firewall/enable-firewall | cut -c1-64)"; DEBIAN_FRONTEND=noninteractive dpkg -i /root/u15.deb 2>&1 | grep -v -E "^\s*$|^\+|INFO:" | tail -8; echo "dpkg -i exit ${PIPESTATUS[0]}"; rm -f /root/u15.deb; echo "after: $(dpkg-query -W -f="\${Package} \${Version} \${db:Status-Abbrev}" whonix-firewall) enable-firewall sha256 $(sha256sum /usr/libexec/whonix-firewall/enable-firewall | cut -c1-64)"; echo "dpkg --verify whonix-firewall: $(dpkg --verify whonix-firewall 2>&1 | wc -l) differing files"; dpkg --audit 2>&1 | head -3' < /dev/null
qvm-shutdown --wait whonix-gateway-18 < /dev/null; echo "template shutdown: exit $?"
say "done"
