ssh dom0 bash << 'EOF'
set -euo pipefail
for t in template-d13min template-f44min; do
  if qvm-check --running "$t" 2>/dev/null; then
    qvm-run --no-gui -p -u root "$t" "dpkg-query -W qubes-core-agent qubes-core-agent-networking nftables conntrack iproute2 socat tinyproxy python3-qubesdb 2>/dev/null || rpm -q qubes-core-agent qubes-core-agent-systemd qubes-core-agent-networking iproute nftables conntrack-tools socat tinyproxy python3-qubesdb; sync" > "/root/test/meta/${t}-pkgs.txt" 2>&1 || true
    qvm-shutdown --wait --timeout 90 "$t" || qvm-kill "$t"
  fi
done

for spec in \
  "fw-d13:template-d13min:uplink" \
  "fw-f44:template-f44min:uplink" \
  "net-d13:template-d13min:" \
  "net-f44:template-f44min:"
do
  IFS=: read -r name tpl net <<< "$spec"
  if ! qvm-check -q "$name" 2>/dev/null; then
    qvm-create -t "$tpl" -l red --property netvm="$net" --property provides_network=True --property memory=450 --property maxmem=0 "$name"
    qvm-features "$name" ipv6 1
    qvm-service "$name" qubes-firewall on
  fi
done

qvm-firewall client reset
qvm-firewall client del --rule-no 0
qvm-firewall client add accept dst4=203.0.113.10/32 proto=tcp dstports=8080
qvm-firewall client add accept dst4=203.0.113.10/32 proto=udp dstports=9999
qvm-firewall client add accept specialtarget=dns
qvm-firewall client add accept dst6=2001:db8:113::10/128 proto=tcp dstports=8080
qvm-firewall client add accept dst6=2001:db8:113::10/128 proto=udp dstports=9999
qvm-firewall client add drop
qvm-firewall client list

echo "=== Configure uplink dummy IPs + firewall input allow + uplink responder ==="
qvm-run --no-gui -p -u root uplink 'cat > /tmp/tst_uplink_srv.py' < /root/test/scripts/tst_uplink_srv.py
qvm-run --no-gui -p -u root uplink bash << 'INNER'
set -euo pipefail
ip link show dum0 >/dev/null 2>&1 || ip link add dum0 type dummy
for ip4 in 203.0.113.10/32 198.51.100.77/32 198.51.100.53/32 10.139.1.1/32; do
  ip addr replace "$ip4" dev dum0
done
for ip6 in 2001:db8:113::10/128 2001:db8:100::77/128 2001:db8:100::53/128; do
  ip -6 addr replace "$ip6" dev dum0
done
ip link set dum0 up
nft flush chain ip qubes custom-input
nft add rule ip qubes custom-input iifgroup 2 tcp dport { 8080, 53 } accept
nft add rule ip qubes custom-input iifgroup 2 udp dport { 9999, 53 } accept
nft flush chain ip6 qubes custom-input
nft add rule ip6 qubes custom-input iifgroup 2 tcp dport 8080 accept
nft add rule ip6 qubes custom-input iifgroup 2 udp dport 9999 accept
pkill -f tst_uplink_srv.py || true
nohup python3 /tmp/tst_uplink_srv.py > /tmp/tst_uplink_srv.log 2>&1 </dev/null &
sleep 1
cat /tmp/tst_uplink_srv.log
ip -br addr
INNER
qvm-ls --all | grep -E "tst|NAME"
EOF
