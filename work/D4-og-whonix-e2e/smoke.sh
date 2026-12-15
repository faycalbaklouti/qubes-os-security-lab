#!/bin/bash
# container smoke test of og_client.py (not the e2e proof)
B=/w/bundle; mkdir -p /w/smoke; cd /w/smoke
ip addr add 10.137.0.1/32 dev lo; ip link set lo up
mkdir -p /tmp/td; chmod 700 /tmp/td
tor --DataDirectory /tmp/td --ControlPort 127.0.0.1:9052 --CookieAuthentication 1 --CookieAuthFile /tmp/td/cookie --SocksPort 127.0.0.1:9050 --Log "notice file /w/smoke/tor.log" --RunAsDaemon 1
for i in $(seq 240); do grep -q "Bootstrapped 100" tor.log 2>/dev/null && break; sleep 1; done; grep Bootstrapped tor.log | tail -1
for prof in 40_bisq 40_onionshare; do
  rm -f /etc/onion-grater.d/*; mkdir -p /etc/onion-grater.d; cp $B/fixed/$prof.yml /etc/onion-grater.d/
  $B/fixed/onion-grater --listen-address 10.137.0.1 --listen-port 9051 --control-cookie-path /tmp/td/cookie > og-$prof.log 2>&1 &
  OG=$!; sleep 2
  if [ $prof = 40_bisq ]; then
    python3 $B/og_client.py listen 10.137.0.1 200 A-$prof.json & AL=$!
    sleep 3; timeout 600 python3 $B/og_client.py bisq 10.137.0.1 B-$prof.json duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad am55b27ihv7cj2kdnv5wqkk4imdg6p6266u5exmhggroakarxzkaamid
  else
    python3 $B/og_client.py listen 10.137.0.1 60 A-$prof.json & AL=$!
    sleep 3; timeout 300 python3 $B/og_client.py share 10.137.0.1 B-$prof.json
  fi
  kill $AL; kill $OG; sleep 1
done
