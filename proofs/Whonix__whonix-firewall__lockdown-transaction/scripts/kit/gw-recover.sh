#!/bin/bash
# Fix the typo and restart: the normal, successful reload path. Then check that Tor works again.
rm -f /usr/local/etc/whonix_firewall.d/50_user.conf
t0=$(date +%s.%N)
systemctl restart whonix-firewall; rc=$?
echo "systemctl restart whonix-firewall (config fixed): exit $rc; state: $(systemctl is-active whonix-firewall)"
journalctl -u whonix-firewall --no-pager -q --since "@${t0%.*}" | grep -E "OK: Whonix firewall loaded|ERROR" | cut -c1-160
nft list ruleset | grep -E "hook (input|forward|output)" | sort | uniq -c
for i in $(seq 1 60); do
  python3 /run/u15/torstat.py > /run/u15/out/ts.txt 2>&1
  grep -q "PROGRESS=100" /run/u15/out/ts.txt && grep -q "circuit-established=1" /run/u15/out/ts.txt && break
  sleep 3
done
cat /run/u15/out/ts.txt
for try in 1 2; do
  out=$(curl.anondist-orig --disable -s --max-time 60 --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/api/ip 2>&1); rc=$?
  echo "fetch through Tor (gateway SocksPort), attempt $try: curl exit $rc $out"
  [ $rc = 0 ] && break
done
