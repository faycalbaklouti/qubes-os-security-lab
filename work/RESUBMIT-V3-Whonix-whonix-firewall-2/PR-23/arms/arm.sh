#!/bin/bash
## usage: unshare -mn bash arm.sh <enable-firewall file> <label> <preload: yes|no> [nftables_cmd]
set -o nounset -o pipefail
file="$1"; label="$2"; preload="$3"; cmd="${4:-}"
mount -t tmpfs none /run
work="$(mktemp -d)"
echo "=== arm ${label}: enable-firewall sha256 $(sha256sum "${file}" | cut -c1-16), preload=${preload}, nftables_cmd=${cmd:-nft}"
if [ "${preload}" = "yes" ]; then
  nft --file - <<'EOF'
table inet nat {
  chain prerouting { type nat hook prerouting priority dstnat; policy accept; }
  chain output { type nat hook output priority -100; policy accept; }
}
table inet filter {
  chain input { type filter hook input priority 0; policy drop; iifname "lo" accept; }
  chain forward { type filter hook forward priority 0; policy drop; }
  chain output { type filter hook output priority 0; policy drop; oifname "lo" accept; }
}
EOF
  echo "loaded first: $(nft list ruleset | grep -c 'hook') base chains, $(nft list tables | wc -l) tables"
fi
stdbuf -oL nft monitor > "${work}/mon.log" 2>&1 &
mon=$!
sleep 0.5
rc=0
if [ -n "${cmd}" ]; then
  nftables_cmd="${cmd}" bash "${file}" > "${work}/ef.log" 2>&1 || rc=$?
else
  bash "${file}" > "${work}/ef.log" 2>&1 || rc=$?
fi
sleep 0.5
kill "${mon}"
echo "enable-firewall exit ${rc}; failed.status: $(ls /run/anon-firewall/failed.status 2>&1)"
sed 's/^/  output: /' "${work}/ef.log"
echo "nft transactions (new generation lines): $(grep -c 'new generation' "${work}/mon.log")"
echo "ruleset afterwards:"
nft list ruleset | sed 's/^/  /'
rm -rf "${work}"
