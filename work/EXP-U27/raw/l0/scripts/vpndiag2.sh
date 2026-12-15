. /root/completion-20261212/EXP-U27/tools/lib.sh
qr e2e-u27-vpn "setsid nohup timeout 14 tcpdump -ni any -c 40 -e 'icmp or (udp and not port 51820)' > /tmp/td.txt 2>&1 < /dev/null & true"
sleep 2
qr e2e-u27-vc 'ping -c 3 -W 2 198.51.100.77 | tail -1; ip -br a; ip neigh; ip r'
sleep 10
echo "== vpn tcpdump"; qr e2e-u27-vpn 'cat /tmp/td.txt'
echo "== vpn state"; qr e2e-u27-vpn "ip -br a; ip -s link show vif18.0 | head -6; sysctl net.ipv4.conf.vif18/0.rp_filter net.ipv4.conf.default.rp_filter; ip route get 198.51.100.77 from 10.137.0.31 iif vif18.0 2>&1; ip route get 198.51.100.77 2>&1; nft list ruleset | grep -E 'counter packets [1-9]' "
