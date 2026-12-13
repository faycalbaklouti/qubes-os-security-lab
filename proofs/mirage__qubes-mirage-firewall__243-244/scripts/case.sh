#!/bin/bash
# dom0 driver for one test pass (MV2-T, bare-metal host 2).
# usage: case.sh <normal|flip> <kernel-dir-name> <label> <rules-file|-> <dns-silent 0|1> <probe>...
# rules-file: one "qvm-firewall add" argument list per line; "-" = default accept-all.
set -u
TOPO=$1 K=$2 LABEL=$3 RULES=$4 SILENT=$5; shift 5
D=/root/e2e/MV2-T/fw; . $D/topo.sh "$TOPO"
O=$D/out/$LABEL; rm -rf "$O"; mkdir -p "$O"
exec > >(tee "$O/run.txt") 2>&1
echo "### pass $LABEL  topology=$TOPO  kernel=$K  dns-silent=$SILENT  $(date -u +%FT%TZ)"
if [ "$TOPO" = flip ]; then qvm-shutdown --wait --force $CLI $NET $FW 2>/dev/null; else qvm-shutdown --wait --force $CLI $FW 2>/dev/null; fi
qvm-prefs $FW kernel "$K"
qvm-firewall $CLI reset
if [ "$RULES" != - ]; then
  qvm-firewall $CLI del --rule-no 0
  while read -r l; do [ -n "$l" ] && qvm-firewall $CLI add $l; done < "$D/$RULES"
fi
echo "--- client firewall (qvm-firewall $CLI list)"; qvm-firewall $CLI list
CON=/var/log/xen/console/guest-$FW.log; N0=$(cat $CON 2>/dev/null | wc -l)
qvm-start $FW || { echo FIREWALL START FAILED; exit 1; }
if [ "$TOPO" = flip ]; then
  echo "--- firewall kernelopts: $(qvm-prefs $FW kernelopts)  netvm: '$(qvm-prefs $FW netvm)'"
  qvm-start $NET || { echo GATEWAY START FAILED; exit 1; }
  echo "--- OpenBSD-like gateway $NET ($(qvm-prefs $NET ip)), netvm $(qvm-prefs $NET netvm): services"
  netprep
fi
if [ "$SILENT" = 1 ]; then qvm-run -p -u root $NET 'touch /run/dns-silent'; else qvm-run -p -u root $NET 'rm -f /run/dns-silent'; fi
qvm-start $CLI || { echo CLIENT START FAILED; exit 1; }
FWID=$(xl domid $FW)
echo "--- firewall domain: domid $FWID, kernel loaded by Xen:"
xl list -l $FW | grep -m1 '"kernel"'
sha256sum /var/lib/qubes/vm-kernels/$K/vmlinuz
qvm-run -p -u root $CLI 'cat > /root/client.py' < $D/client.py
L0=$(qvm-run -p -u root $NET 'wc -l < /root/responder.log')
qvm-run -p -u root $NET "pkill -f \"^python3 /root/sniff\"; (setsid python3 /root/sniff.py $FWIP 300 /root/cap.pcap > /root/sniff.txt 2>&1 < /dev/null &)"
sleep 3
echo "--- probes from $CLI ($(qvm-prefs $CLI ip))"
qvm-run -p -u root $CLI "python3 /root/client.py $*"
echo "--- waiting for capture to end"; sleep 2
qvm-run -p -u root $NET 'sleep 3; pkill -f "^python3 /root/sniff"; sleep 1'
qvm-run -p -u root $NET 'cat /root/cap.pcap' > "$O/netvm-uplink.pcap"
echo "--- packets from the firewall ($FWIP) seen in $NET"
qvm-run -p -u root $NET 'cat /root/sniff.txt' | tee "$O/netvm-uplink.txt"
echo "--- DNS queries the test resolver in $NET received"
qvm-run -p -u root $NET "tail -n +$((L0+1)) /root/responder.log" | tee "$O/dns-log.txt"
echo "--- firewall console (new lines)"; tail -n +$((N0+1)) $CON > "$O/fw-console.txt"
grep -v -i debug "$O/fw-console.txt" | grep -iE 'rule|resolv|uplink|dns|drop|error|warn' | tail -40
