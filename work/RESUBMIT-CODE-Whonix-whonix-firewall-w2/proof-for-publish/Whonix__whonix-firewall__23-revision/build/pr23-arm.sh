#!/bin/bash
## usage (inside the container): pr23-arm.sh <tree dir> <label> <preload: yes|no> [nftables_cmd]
set -o nounset -o pipefail
tree="$1"; label="$2"; preload="$3"; cmd="${4:-}"
echo "=== arm ${label}: enable-firewall sha256 $(sha256sum "${tree}/usr/libexec/whonix-firewall/enable-firewall" | cut -c1-16), preload=${preload}, nftables_cmd=${cmd:-nft}"
nft flush ruleset
rm -rf /run/anon-firewall /run/qubes-service
if [ "${preload}" = "yes" ]; then
  nft --file /out/pr22-rev/gateway-default.nft && echo "loaded first: the gateway ruleset the suite generated ($(nft list ruleset | grep -c 'hook') base chains, $(nft list tables | wc -l) tables)"
fi
stdbuf -oL nft monitor > /tmp/mon.log 2>&1 &
mon=$!
sleep 0.5
t0=$(date +%s%N)
rc=0
if [ -n "${cmd}" ]; then
  nftables_cmd="${cmd}" bash "${tree}/usr/libexec/whonix-firewall/enable-firewall" > /tmp/ef.log 2>&1 || rc=$?
else
  bash "${tree}/usr/libexec/whonix-firewall/enable-firewall" > /tmp/ef.log 2>&1 || rc=$?
fi
t1=$(date +%s%N)
sleep 0.5
kill "${mon}"
echo "enable-firewall exit ${rc} after $(( (t1 - t0) / 1000000 )) ms; failed.status: $(ls /run/anon-firewall/failed.status 2>&1)"
sed 's/^/  stderr: /' /tmp/ef.log
echo "nft transactions (new generation lines): $(grep -c 'new generation' /tmp/mon.log)"
grep -E '^(delete|add) (table|chain)' /tmp/mon.log | sed 's/^/  /'
echo "ruleset afterwards:"
nft list ruleset | sed 's/^/  /'
