#!/bin/bash
## usage: unshare -mn bash timing.sh <enable-firewall file> <label> <preload: yes|no> [nftables_cmd]
## Prints how long enable-firewall (here only the lockdown, no Whonix marker file) takes, five runs.
set -o nounset -o pipefail
file="$1"; label="$2"; preload="$3"; cmd="${4:-nft}"
mount -t tmpfs none /run
times=""
for run in 1 2 3 4 5; do
  nft flush ruleset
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
  fi
  t0=$(date +%s%N)
  nftables_cmd="${cmd}" bash "${file}" > /dev/null 2>&1 || true
  t1=$(date +%s%N)
  times="${times} $(( (t1 - t0) / 1000000 ))"
  nft list chain inet filter output | grep -q 'policy drop' || times="${times}(no-drop!)"
done
echo "${label} preload=${preload}: ms per run:${times}"
