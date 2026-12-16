#!/bin/bash
## usage (dom0): arm.sh LABEL DEB  -- install DEB in the running workstation, restart the firewall, run the probes with
## a sniffer on the gateway's interface to the workstation. Log: /root/kit-rv3wfw/LABEL.log
set -u
L=$1; DEB=$2; GW=rv3wfw-gw; WS=rv3wfw-ws
mkdir -p /root/kit-rv3wfw
exec > >(tee "/root/kit-rv3wfw/$L.log") 2>&1
say() { echo; echo "##### [$(date -u +%FT%T.%3NZ)] $*"; }
say "Whonix/whonix-firewall#22, arm $L"
echo "dom0: $(rpm -q qubes-core-dom0 xen-hypervisor | tr '\n' ' ')"
qvm-ls --raw-data --fields NAME,STATE,TEMPLATE,NETVM $GW $WS
if [ "$DEB" != none ]; then
  say "install $(basename "$DEB") (sha256 $(sha256sum "$DEB" | cut -c1-16)) in the running workstation"
  qvm-run --no-gui -p -u root $WS 'cat > /tmp/wf.deb' < "$DEB"
  qvm-run --no-gui -p -u root $WS 'dpkg -i /tmp/wf.deb > /tmp/dpkg.log 2>&1; echo "dpkg -i exit $?"; dpkg --verify whonix-firewall && echo "dpkg --verify clean"; systemctl restart whonix-firewall; echo "restart: $(systemctl is-active whonix-firewall)"' < /dev/null
fi
GW4=$(qvm-prefs $GW ip); WSIP=$(qvm-prefs $WS ip)
read -r VIF GWMAC GW6 <<< "$(qvm-run --no-gui -p -u root $GW "v=\$(ip -o route get $WSIP | sed -n 's/.* dev \([^ ]*\).*/\1/p'); echo \$v \$(cat /sys/class/net/\$v/address) \$(ip -6 -o addr show dev \$v scope link | awk '{print \$4}' | cut -d/ -f1)" < /dev/null)"
echo "gateway interface to the workstation: $VIF mac=$GWMAC link-local=$GW6; gateway IPv4 $GW4"
M="PR22-$L-$(date +%s)"
qvm-run --no-gui -p -u root $GW "systemctl reset-failed kitsniff 2>/dev/null; systemd-run --quiet --unit kitsniff python3 /run/kit/gw-sniff6.py $VIF 60 $M /run/kit/sniff-$M.txt; sleep 1; echo sniffer \$(systemctl is-active kitsniff)" < /dev/null
qvm-run --no-gui -p -u root $WS "bash /run/kit/ws-side.sh $M $GW4 $GW6 $GWMAC" < /dev/null
say "what arrived on the gateway's $VIF"
qvm-run --no-gui -p -u root $GW "for i in \$(seq 1 90); do systemctl is-active -q kitsniff || break; sleep 1; done; cat /run/kit/sniff-$M.txt" < /dev/null
say "done"
