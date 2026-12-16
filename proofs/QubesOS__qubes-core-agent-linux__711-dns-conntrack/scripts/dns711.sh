#!/bin/bash
set -u
. /root/lab/lib.sh
LABEL=$1 NT=$2
BASET=${BASET:-fedora-44-xfce}
header "run $LABEL: net qube $NET on template $NT, client $CL -> $NET -> uplink qube $UP"

qvm-check -q $UP 2>/dev/null || qvm-create -q -C AppVM -t "$BASET" -l red --prop provides_network=True --prop netvm= --prop memory=400 --prop maxmem=400 $UP
qvm-kill $CL >/dev/null 2>&1; qvm-check -q $CL 2>/dev/null && qvm-prefs $CL netvm ''
qvm-kill $NET >/dev/null 2>&1; qvm-remove -f $NET >/dev/null 2>&1
qvm-check -q $NET 2>/dev/null && { echo NET_QUBE_NOT_REMOVED; exit 1; }
qvm-create -q -C AppVM -t "$NT" -l red --prop provides_network=True --prop netvm=$UP --prop memory=500 --prop maxmem=500 $NET
qvm-service $NET qubes-firewall on
if qvm-check -q $CL 2>/dev/null; then qvm-kill $CL >/dev/null 2>&1; qvm-prefs $CL netvm $NET; else qvm-create -q -C AppVM -t "$BASET" -l red --prop netvm=$NET --prop memory=400 --prop maxmem=400 $CL; fi
[ "$(qvm-prefs $NET template)" = "$NT" ] || { echo WRONG_TEMPLATE; exit 1; }
start $UP && start $NET && start $CL || { echo START_FAILED; exit 1; }
put $UP $D/wan_dns.py /root/wan_dns.py
put $CL $D/cli.py /root/cli.py
put $NET $D/netq.sh /root/netq.sh
r $NET 'bash /root/netq.sh versions'
echo "ipv6 feature of $NET: '$(qvm-features $NET ipv6 2>/dev/null)' (empty: off, the default)"

say "uplink qube: two DNS servers, OLD 192.0.2.53 and NEW 198.51.100.53, each also listening on TCP 53 and TCP 8080"
r $UP 'ip addr add 192.0.2.53/32 dev lo 2>/dev/null; ip addr add 198.51.100.53/32 dev lo 2>/dev/null
nft flush chain ip qubes custom-input
nft add rule ip qubes custom-input ip daddr { 192.0.2.53, 198.51.100.53 } accept
pkill -f wan_dns.py; : > /root/dns-server.log
nohup python3 /root/wan_dns.py >/dev/null 2>&1 &
sleep 1; ss -lun | grep -c ":53 "'
mark() { r $UP "echo \"\$(date +%s.%N | cut -c1-14) MARK $*\" >> /root/dns-server.log"; }
show() { r $NET "bash /root/netq.sh show '$*'"; }
client() { r $CL "python3 /root/cli.py $*" >> /tmp/rccal-clients-$LABEL.txt 2>&1 & }
: > /tmp/rccal-clients-$LABEL.txt

say "phase A: DNS of the net qube = OLD"
r $NET 'bash /root/netq.sh init; bash /root/netq.sh setdns 192.0.2.53'
r $UP ': > /root/dns-server.log'
mark A OLD
client udp 10.139.1.1 53 40053 50
client udp 10.139.1.2 53 40054 50
client tcp 10.139.1.1 53 40153 50
client tcp 10.139.1.2 53 40155 50
client tcp 192.0.2.53 8080 40180 50
client udp 192.0.2.53 53 40057 50
client udp 10.139.1.1 5353 40058 50
sleep 8
show "phase A, after 8 s of client traffic"
r $NET 'bash /root/netq.sh rerun'
show "phase A, right after a run that changed nothing"

say "phase A2: a second DNS server appears (OLD stays first): only the secondary Qubes DNS address changes"
mark to A2
r $NET 'bash /root/netq.sh setdns 192.0.2.53 198.51.100.53'
mark A2 OLD+NEW
client udp 10.139.1.1 53 40061 2
client udp 10.139.1.2 53 40062 2
sleep 9
show "phase A2, 9 s after the change"

say "phase B: DNS switched to NEW only"
mark to B
r $NET 'bash /root/netq.sh setdns 198.51.100.53'
mark B NEW
client udp 10.139.1.1 53 40063 2
client udp 10.139.1.2 53 40064 2
sleep 3
client tcp 10.139.1.1 53 40154 26
sleep 8
show "phase B, 11 s after the switch"

say "phase C: no DNS (dnat-dns drops)"
mark to C
r $NET "bash /root/netq.sh setdns ''"
mark C none
client udp 10.139.1.1 53 40065 2
client udp 10.139.1.2 53 40066 2
wait
show "phase C, at the end"
mark end
sort /tmp/rccal-clients-$LABEL.txt

say "what each upstream server received from the client's sockets, per phase ('to X': while the change to X was being made)"
r $UP "awk '/MARK/ {ph=\$3\" \"\$4; next} match(\$0, /:40[0-9][0-9][0-9] /) {c[ph\" | \"\$2\" \"\$3\" | client port \"substr(\$0, RSTART+1, 5)]++} END {for (k in c) print \"count | phase \" k \" | \" c[k]}' /root/dns-server.log | sort"

say "must keep working: DNS back to OLD, new client sockets get answers on both Qubes DNS addresses"
r $NET 'bash /root/netq.sh setdns 192.0.2.53'
r $CL 'python3 /root/cli.py udp 10.139.1.1 53 40055 3; python3 /root/cli.py udp 10.139.1.2 53 40056 3'

say "must keep working: a failing nft is reported"
r $NET 'bash /root/netq.sh fakenft 198.51.100.53'
r $NET 'bash /root/netq.sh setdns 192.0.2.53' >/dev/null

say "a failing conntrack: the new rules are loaded all the same"
r $NET 'bash /root/netq.sh fakeconntrack 198.51.100.53'
r $NET 'bash /root/netq.sh setdns 192.0.2.53' >/dev/null
r $NET 'bash /root/netq.sh journal'
say "end $LABEL"
