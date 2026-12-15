#!/bin/bash
GW_IP=$(cat /run/kit/gw-ip)
# usage: cap-stop.sh TRIAL
T=$1; F=/run/kit/$T.pcap
kill -INT $(cat /run/kit/cap.pid) 2>/dev/null; sleep 0.7
echo "$(hostname): $F $(stat -c %s $F) bytes, $(tcpdump -nn -r $F 2>/dev/null | wc -l) packets"
echo "--- everything test-gw sent (count, family, destination, protocol):"
tcpdump -nn -q -r $F 'src host ${GW_IP}' 2>/dev/null | awk '{print $2, $5, $6}' | sort | uniq -c | sort -rn | head -25
N=$(tcpdump -nn -r $F 'dst net 192.0.2.0/24' 2>/dev/null | wc -l)
echo "--- probe packets that left test-gw (dst 192.0.2.0/24): $N"
tcpdump -nn -tt -A -r $F 'dst net 192.0.2.0/24 and udp' 2>/dev/null | grep -E "^[0-9]+\.[0-9]+ IP|EXP-U15" | sed -n '1,4p'
tcpdump -nn -tt -r $F 'dst net 192.0.2.0/24' 2>/dev/null | awk 'NR==1{f=$1} {l=$1; if ($0 ~ /UDP/) u++; else t++; split($3,a,"."); s[a[1]"."a[2]"."a[3]"."a[4]]++} END{ if (NR) { printf "first %s last %s span %.1f ms; udp %d, tcp %d; by source:", f, l, (l-f)*1000, u, t; for (k in s) printf " %s=%d", k, s[k]; print "" } }'
tcpdump -nn -r $F 'dst net 192.0.2.0/24' -w /run/kit/$T-probes.pcap 2>/dev/null
