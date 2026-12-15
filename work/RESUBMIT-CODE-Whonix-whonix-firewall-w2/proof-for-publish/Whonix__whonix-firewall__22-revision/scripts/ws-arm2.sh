#!/bin/bash
## usage (dom0): ws-arm2.sh LABEL  -- Whonix/whonix-firewall#22 arm with few qrexec calls; log in /root/kit/LABEL/run.log
set -u
L=$1
OUT=/root/kit/$L
mkdir -p "$OUT"
exec > >(tee "$OUT/run.log") 2>&1
say() { echo; echo "##### [$(date -u +%FT%T.%3NZ)] $*"; }
say "Whonix/whonix-firewall#22, arm $L"
echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) $(rpm -q qubes-core-dom0 xen-hypervisor | tr '\n' ' ')"
qvm-ls --raw-data --fields NAME,STATE,TEMPLATE,NETVM,IP test-gw test-ws
GW4=$(qvm-prefs test-gw ip)
WSIP=$(qvm-prefs test-ws ip)
INFO=$(qvm-run --no-gui -p -u root test-gw "v=\$(ip -o route get $WSIP | sed -n 's/.* dev \([^ ]*\).*/\1/p'); echo \$v \$(cat /proc/sys/net/ipv6/conf/\$v/disable_ipv6) \$(cat /sys/class/net/\$v/address) \$(ip -6 -o addr show dev \$v scope link | awk '{print \$4}' | cut -d/ -f1)" < /dev/null)
read -r VIF VIF6 GWMAC GW6 <<< "$INFO"
echo "gateway interface to the workstation: $VIF disable_ipv6=$VIF6 mac=$GWMAC link-local=$GW6; gateway IPv4 $GW4"
M="PR22-$L-$(date +%s)"
say "start the sniffer on the gateway's $VIF (120 s)"
qvm-run --no-gui -p -u root test-gw "systemctl reset-failed kitsniff 2>/dev/null; systemd-run --quiet --unit kitsniff python3 /run/kit/gw-sniff6.py $VIF 120 $M /run/kit/out/sniff-$M.txt; sleep 1; systemctl is-active kitsniff" < /dev/null
qvm-run --no-gui -p -u root test-ws "bash /run/kit/ws-side.sh $M $GW4 $GW6 $GWMAC" < /dev/null
say "what arrived on the gateway's $VIF"
qvm-run --no-gui -p -u root test-gw "for i in \$(seq 1 150); do systemctl is-active -q kitsniff || break; sleep 1; done; cat /run/kit/out/sniff-$M.txt" < /dev/null
say "done"
