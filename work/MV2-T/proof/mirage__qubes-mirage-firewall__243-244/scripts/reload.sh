#!/bin/bash
# Normal-use regression and live rule reload, on the firewall booted by the
# previous case.sh pass (left running).  usage: reload.sh <normal|flip> <label>
set -u
TOPO=$1 L=$2; D=/root/e2e/MV2-T/fw; . $D/topo.sh "$TOPO"
O=$D/out/$L; mkdir -p "$O"
exec > >(tee "$O/reload.txt") 2>&1
CON=/var/log/xen/console/guest-$FW.log; N0=$(cat $CON | wc -l)
P="udp:198.51.100.7:9999:R-echo http:198.51.100.7 dnsudp:10.139.1.1:example.com"
step() {
  echo "--- $1"; qvm-firewall $CLI list; sleep 3
  qvm-run -p -u root $NET "pkill -f \"^python3 /root/sniff\"; (setsid python3 /root/sniff.py $FWIP 300 /root/cap.pcap > /root/sniff.txt 2>&1 < /dev/null &)"
  sleep 2
  qvm-run -p -u root $CLI "python3 /root/client.py $P"
  qvm-run -p -u root $NET 'sleep 3; pkill -f "^python3 /root/sniff"; sleep 1'
  echo "  packets from the firewall seen in $NET:"
  qvm-run -p -u root $NET 'cat /root/sniff.txt' | cut -d' ' -f2- | cut -c1-100 | sed 's/^/  /'
}
echo "### reload $L  topology=$TOPO  firewall $FW kernel $(qvm-prefs $FW kernel)  $(date -u +%FT%TZ)"
qvm-firewall $CLI reset
qvm-firewall $CLI del --rule-no 0
qvm-firewall $CLI add drop proto=udp dstports=9999
qvm-firewall $CLI add accept
step "rules changed while running: drop udp/9999, accept rest"
qvm-firewall $CLI reset
step "rules reset to accept all"
echo "--- firewall console lines about rule changes"
tail -n +$((N0+1)) $CON | grep -A3 "New firewall rules" | cut -c1-160
