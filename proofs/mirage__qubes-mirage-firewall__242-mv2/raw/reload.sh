#!/bin/bash
# Normal-use regression and live rule reload, on the firewall booted by the
# previous case.sh pass (left running).  usage: reload.sh <label>
set -u
L=$1; O=/root/e2e/MV2/fw/out/$L; mkdir -p "$O"
exec > >(tee "$O/reload.txt") 2>&1
FWIP=$(qvm-prefs e2e-mv2-ffw ip)
CON=/var/log/xen/console/guest-e2e-mv2-ffw.log; N0=$(cat $CON | wc -l)
P="udp:198.51.100.7:9999:R-echo http:198.51.100.7 dnsudp:10.139.1.1:example.com"
step() {
  echo "--- $1"; qvm-firewall e2e-mv2-fclient list; sleep 3
  qvm-run -p -u root e2e-mv2-fnet "pkill -f \"^python3 /root/sniff\"; (setsid python3 /root/sniff.py $FWIP 300 /root/cap.pcap > /root/sniff.txt 2>&1 < /dev/null &)"
  sleep 2
  qvm-run -p -u root e2e-mv2-fclient "python3 /root/client.py $P"
  qvm-run -p -u root e2e-mv2-fnet 'sleep 3; pkill -f "^python3 /root/sniff"; sleep 1'
  echo "  packets from the firewall seen in e2e-mv2-fnet:"
  qvm-run -p -u root e2e-mv2-fnet 'cat /root/sniff.txt' | cut -d' ' -f2- | cut -c1-100 | sed 's/^/  /'
}
qvm-firewall e2e-mv2-fclient reset
qvm-firewall e2e-mv2-fclient del --rule-no 0
qvm-firewall e2e-mv2-fclient add drop proto=udp dstports=9999
qvm-firewall e2e-mv2-fclient add accept
step "rules changed while running: drop udp/9999, accept rest"
qvm-firewall e2e-mv2-fclient reset
step "rules reset to accept all"
echo "--- firewall console lines about rule changes"
tail -n +$((N0+1)) $CON | grep -A3 "New firewall rules" | cut -c1-160
