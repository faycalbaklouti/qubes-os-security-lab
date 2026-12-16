#!/bin/bash
set -u
. /root/lab/lib.sh
LABEL=$1 NT=$2
BASET=${BASET:-fedora-44-xfce}
header "run $LABEL (NetworkManager): net qube $NET on template $NT with the network-manager service, client $CL -> $NET -> uplink qube $UP"

qvm-check -q $UP 2>/dev/null || qvm-create -q -C AppVM -t "$BASET" -l red --prop provides_network=True --prop netvm= --prop memory=400 --prop maxmem=400 $UP
qvm-kill $CL >/dev/null 2>&1; qvm-check -q $CL 2>/dev/null && qvm-prefs $CL netvm ''
qvm-kill $NET >/dev/null 2>&1; qvm-remove -f $NET >/dev/null 2>&1
qvm-check -q $NET 2>/dev/null && { echo NET_QUBE_NOT_REMOVED; exit 1; }
qvm-create -q -C AppVM -t "$NT" -l red --prop provides_network=True --prop netvm=$UP --prop memory=500 --prop maxmem=500 $NET
qvm-service $NET qubes-firewall on
qvm-service $NET network-manager on
if qvm-check -q $CL 2>/dev/null; then qvm-kill $CL >/dev/null 2>&1; qvm-prefs $CL netvm $NET; else qvm-create -q -C AppVM -t "$BASET" -l red --prop netvm=$NET --prop memory=400 --prop maxmem=400 $CL; fi
[ "$(qvm-prefs $NET template)" = "$NT" ] || { echo WRONG_TEMPLATE; exit 1; }
start $UP && start $NET && start $CL || { echo START_FAILED; exit 1; }
put $UP $D/wan_dns.py /root/wan_dns.py
put $CL $D/cli.py /root/cli.py
put $NET $D/netq.sh /root/netq.sh
put $NET $D/nmq.sh /root/nmq.sh
r $NET 'bash /root/netq.sh versions; systemctl is-active NetworkManager NetworkManager-dispatcher | tr "\n" " "; echo'

r $UP 'ip addr add 192.0.2.53/32 dev lo 2>/dev/null; ip addr add 198.51.100.53/32 dev lo 2>/dev/null
nft flush chain ip qubes custom-input
nft add rule ip qubes custom-input ip daddr { 192.0.2.53, 198.51.100.53 } accept
pkill -f wan_dns.py; : > /root/dns-server.log
nohup python3 /root/wan_dns.py >/dev/null 2>&1 &
sleep 1'
mark() { r $UP "echo \"\$(date +%s.%N | cut -c1-14) MARK $*\" >> /root/dns-server.log"; }
show() { r $NET "bash /root/nmq.sh show '$*'"; }

say "NetworkManager sets the uplink connection's DNS server to OLD"
since=$(r $NET 'date "+%Y-%m-%d %H:%M:%S"')
r $NET 'bash /root/nmq.sh uplink-dns 192.0.2.53'
r $UP ': > /root/dns-server.log'
show "DNS = OLD"
mark A OLD
r $CL 'python3 /root/cli.py udp 10.139.1.1 53 40053 24' > /tmp/rccal-nm-udp-$LABEL.txt 2>&1 &
r $CL 'python3 /root/cli.py tcp 10.139.1.1 53 40153 24' > /tmp/rccal-nm-tcp-$LABEL.txt 2>&1 &
sleep 8
show "after 8 s of client traffic"

say "a second NetworkManager connection with its own DNS server (NEW) comes up; the uplink keeps its address"
mark to B
r $NET 'bash /root/nmq.sh second-up 198.51.100.53'
mark B NEW
wait
show "at the end"
mark end
cat /tmp/rccal-nm-udp-$LABEL.txt /tmp/rccal-nm-tcp-$LABEL.txt
say "what each upstream server received from the client's sockets, per phase ('to B': while the second connection was coming up)"
r $UP "awk '/MARK/ {ph=\$3\" \"\$4; next} match(\$0, /:40[0-9][0-9][0-9] /) {c[ph\" | \"\$2\" \"\$3\" | client port \"substr(\$0, RSTART+1, 5)]++} END {for (k in c) print \"count | phase \" k \" | \" c[k]}' /root/dns-server.log | sort"
r $NET "bash /root/nmq.sh journal '$since'"
r $NET 'bash /root/netq.sh journal'
say "end $LABEL (NetworkManager)"
