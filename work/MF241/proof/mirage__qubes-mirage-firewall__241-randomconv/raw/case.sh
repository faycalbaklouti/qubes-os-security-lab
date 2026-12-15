#!/bin/bash
# dom0 driver for one test pass.
# usage: case.sh <kernel-dir-name> <label> <rules-file|-> <dns-silent 0|1> <probe>...
# rules-file: one "qvm-firewall add" argument list per line; "-" = default accept-all.
set -u
K=$1 LABEL=$2 RULES=$3 SILENT=$4; shift 4
O=/root/e2e/MF241/out/$LABEL; rm -rf "$O"; mkdir -p "$O"
exec > >(tee "$O/run.txt") 2>&1
echo "### pass $LABEL  kernel=$K  dns-silent=$SILENT  $(date -u +%FT%TZ)"
qvm-shutdown --wait --force e2e-mf241-client e2e-mf241-fw 2>/dev/null
qvm-prefs e2e-mf241-fw kernel "$K"
qvm-firewall e2e-mf241-client reset
if [ "$RULES" != - ]; then
  qvm-firewall e2e-mf241-client del --rule-no 0
  while read -r l; do [ -n "$l" ] && qvm-firewall e2e-mf241-client add $l; done < "$RULES"
fi
echo "--- client firewall (qvm-firewall e2e-mf241-client list)"; qvm-firewall e2e-mf241-client list
if [ "$SILENT" = 1 ]; then qvm-run -p -u root e2e-mf241-net 'touch /run/dns-silent'; else qvm-run -p -u root e2e-mf241-net 'rm -f /run/dns-silent'; fi
CON=/var/log/xen/console/guest-e2e-mf241-fw.log; N0=$(cat $CON 2>/dev/null | wc -l)
qvm-start e2e-mf241-fw && qvm-start e2e-mf241-client || { echo START FAILED; exit 1; }
FWID=$(xl domid e2e-mf241-fw)
echo "--- firewall domain: domid $FWID, kernel loaded by Xen:"
xl list -l e2e-mf241-fw | grep -m1 '"kernel"'
sha256sum /var/lib/qubes/vm-kernels/$K/vmlinuz
FWIP=$(qvm-prefs e2e-mf241-fw ip)
qvm-run -p -u root e2e-mf241-client 'cat > /root/client.py' < /root/e2e/MF241/client.py
qvm-run -p -u root e2e-mf241-net "pkill -f \"^python3 /root/sniff\"; (setsid python3 /root/sniff.py $FWIP 300 /root/cap.pcap > /root/sniff.txt 2>&1 < /dev/null &)"
sleep 3
echo "--- probes from e2e-mf241-client ($(qvm-prefs e2e-mf241-client ip))"
qvm-run -p -u root e2e-mf241-client "python3 /root/client.py $*"
echo "--- waiting for capture to end"; sleep 2
qvm-run -p -u root e2e-mf241-net 'sleep 3; pkill -f "^python3 /root/sniff"; sleep 1'
qvm-run -p -u root e2e-mf241-net 'cat /root/cap.pcap' > "$O/netvm-uplink.pcap"
echo "--- packets from the firewall ($FWIP) seen in e2e-mf241-net"
qvm-run -p -u root e2e-mf241-net 'cat /root/sniff.txt' | tee "$O/netvm-uplink.txt"
echo "--- firewall console (new lines)"; tail -n +$((N0+1)) $CON | tee "$O/fw-console.txt" | grep -v -i debug | tail -40
