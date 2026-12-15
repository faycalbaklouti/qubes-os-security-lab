#!/bin/bash
# container smoke test of og_client.py watch mode (not the e2e proof)
B=/w/bundle; S=/w/smokebin; mkdir -p /w/smoke2; cd /w/smoke2
ip addr add 10.137.0.1/32 dev lo; ip link set lo up
mkdir -p /tmp/td; chmod 700 /tmp/td
tor --DataDirectory /tmp/td --ControlPort 127.0.0.1:9052 --CookieAuthentication 1 --CookieAuthFile /tmp/td/cookie --SocksPort 127.0.0.1:9050 --Log "notice file /w/smoke2/tor.log" --RunAsDaemon 1
for i in $(seq 240); do grep -q "Bootstrapped 100" tor.log 2>/dev/null && break; sleep 1; done
rm -f /etc/onion-grater.d/*; mkdir -p /etc/onion-grater.d; cp $B/fixed/40_bisq.yml /etc/onion-grater.d/
python3 $S/addnewnym.py
$B/fixed/onion-grater --listen-address 10.137.0.1 --listen-port 9051 --control-cookie-path /tmp/td/cookie > og.log 2>&1 &
sleep 2; F=/w/smoke2/A.json
python3 $B/og_client.py watch 10.137.0.1 $F duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad & AP=$!
sleep 3; touch $F.go
for i in $(seq 200); do [ -f $F.ready ] && break; sleep 1; done
python3 $S/visit.py duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad.onion
sleep 10; touch $F.stop; wait $AP
python3 -c 'import json; d=json.load(open("/w/smoke2/A.json")); print(d["steps"]); print([(e["t"], e["action"]) for e in d["events"]])'
