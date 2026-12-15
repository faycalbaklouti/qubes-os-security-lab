#!/bin/bash
# #710 regression: the IPv6-enabled path (qubes-ipv6.nft) on a NetVM with the ipv6 feature on
# usage: s710v6.sh <label> <template> <net-name>
set -u
source /root/completion-20261212/L4/lib.sh
LABEL=$1 T=$2 NET=$3
say() { printf '\n### %s  [%s]\n' "$*" "$(date -u +%FT%TZ)"; }
say "run $LABEL: $NET on $T with ipv6=1"
qvm-shutdown --wait -q --force $NET 2>/dev/null
qvm-check -q $NET 2>/dev/null || { qvm-create -q -C AppVM -t $T -l red --prop provides_network=True --prop netvm=e2e-l4-up --prop qrexec_timeout=1800 --prop memory=500 --prop maxmem=500 $NET; qvm-service $NET qubes-firewall on; }
qvm-features $NET ipv6 1
qvm-start -q $NET
r $NET 'rpm -q qubes-core-agent-networking; qubesdb-read /qubes-ip6 2>&1; nft list tables; echo "[ip6 base chains]"; nft list ruleset ip6 | grep -E "^table|type filter hook (input|forward)"; systemctl is-active qubes-iptables qubes-firewall; journalctl -b -u qubes-iptables --no-pager -o cat | tail -3'
qvm-shutdown --wait -q --force $NET; qvm-features --unset $NET ipv6
say "end $LABEL"
