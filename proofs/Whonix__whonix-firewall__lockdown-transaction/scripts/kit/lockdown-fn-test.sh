#!/bin/bash
# Function-level test of firewall_lockdown() from the installed /usr/libexec/whonix-firewall/enable-firewall.
# It runs in a fresh network namespace: nft tables are per namespace, so the gateway's own ruleset is not touched.
# Case "nft": the real nft. Case "nft-nofile": a stand-in that refuses "--file" and passes every other call to the
# real nft. It exercises the step-by-step fallback of the patched function.
set -u
echo "vm=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
dpkg-query -W -f='${Package} ${Version}\n' whonix-firewall nftables
F=/usr/libexec/whonix-firewall/enable-firewall
echo "sha256 $(sha256sum $F)"
mkdir -p /run/u15/out
sed -n '/^firewall_lockdown() {/,/^}/p' $F > /run/u15/out/lockdown-fn.sh
echo "extracted firewall_lockdown(): $(wc -l < /run/u15/out/lockdown-fn.sh) lines; lines with a transaction attempt (--file -): $(grep -c -- '--file -' /run/u15/out/lockdown-fn.sh)"
cat > /run/u15/nft-nofile <<'EOF'
#!/bin/bash
case "${1:-}" in
  --file|-f) cat > /dev/null; echo "nft-nofile: refusing --file (simulated failure)" >&2; exit 1 ;;
esac
exec /usr/sbin/nft "$@"
EOF
chmod 755 /run/u15/nft-nofile
cat > /run/u15/out/case.sh <<'EOF'
#!/bin/bash
/usr/sbin/nft -f - <<'RULES'
table inet filter {
  chain input { type filter hook input priority 0; policy drop; iifname "lo" accept; }
  chain forward { type filter hook forward priority 0; policy drop; }
  chain output { type filter hook output priority 0; policy drop; meta skuid 0 accept; counter reject; }
}
table inet nat {
  chain prerouting { type nat hook prerouting priority dstnat; }
}
RULES
echo "  stand-in firewall loaded first: $(/usr/sbin/nft list ruleset | grep -c 'hook') base chains, $(/usr/sbin/nft list tables | wc -l) tables"
timeout 3 /usr/sbin/nft monitor > /run/u15/out/mon.txt 2>&1 &
sleep 0.5
nftables_cmd="$1"
source /run/u15/out/lockdown-fn.sh
t0=$(date +%s%N)
firewall_lockdown; rc=$?
t1=$(date +%s%N)
wait
echo "  firewall_lockdown returned $rc after $(( (t1 - t0) / 1000000 )) ms, in $(grep -c 'new generation' /run/u15/out/mon.txt) nft transactions"
echo "  ruleset afterwards:"
/usr/sbin/nft list ruleset | sed 's/^/    /'
EOF
chmod 755 /run/u15/out/case.sh
for cmd in nft /run/u15/nft-nofile; do
  for rep in 1 2 3; do
    echo "--- nftables_cmd=$cmd (run $rep)"
    unshare --net /run/u15/out/case.sh "$cmd" 2>&1 | if [ $rep = 1 ]; then cat; else grep -E "returned|refusing"; fi
  done
done
