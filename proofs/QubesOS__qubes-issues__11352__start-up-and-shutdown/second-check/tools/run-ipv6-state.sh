# ==========================================================
# 6-IPv6: check IPv6 forwarding toggle during start-up and shutdown
# ==========================================================
ev "=== 6-IPv6 START ==="
qvm-shutdown --wait --force c1 fw1 || true
qvm-features up ipv6 1
qvm-features fw1 ipv6 1
qvm-features c1 ipv6 1
qvm-start fw1
qvm-run --pass-io -u root fw1 '
echo "ipv4_fwd=$(cat /proc/sys/net/ipv4/ip_forward)"
echo "ipv6_fwd=$(cat /proc/sys/net/ipv6/conf/all/forwarding)"
echo "qdb_gw6=$(qubesdb-read /qubes-netvm-gateway6 2>&1 || true)"
nft list table ip6 qubes-firewall
' < /dev/null > "$LOGDIR/6-ipv6-state.txt" 2>&1
ev "6-IPv6: checked"
