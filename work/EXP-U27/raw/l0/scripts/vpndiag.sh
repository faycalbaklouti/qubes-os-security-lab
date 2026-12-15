. /root/completion-20261212/EXP-U27/tools/lib.sh
VIF=$(qr e2e-u27-vpn "ip -br l | awk '/^vif/{print \$1}' | cut -d@ -f1 | head -1")
echo "vc vif in vpn: $VIF"
qr e2e-u27-vpn "timeout 12 tcpdump -ni any -c 30 'icmp or udp port 51820' > /tmp/td.txt 2>&1 &" 
qr e2e-u27-up "timeout 12 tcpdump -ni any -c 30 'icmp or udp port 51820' > /tmp/td.txt 2>&1 &"
sleep 2
qr e2e-u27-vc 'ping -c 4 -W 2 198.51.100.77 | tail -2'
sleep 8
echo "== vpn tcpdump"; qr e2e-u27-vpn 'cat /tmp/td.txt'
echo "== up tcpdump"; qr e2e-u27-up 'cat /tmp/td.txt'
echo "== vpn route/wg"; qr e2e-u27-vpn "ip route get 198.51.100.77 iif $VIF from 10.137.0.31 2>&1; wg show wgu27 transfer; wg show wgu27 endpoints; sysctl net.ipv4.ip_forward net.ipv4.conf.all.rp_filter net.ipv4.conf.wgu27.rp_filter 2>&1; nft list chain ip qubes postrouting; nft list chain ip qubes forward | head -20"
echo "== up wg"; qr e2e-u27-up 'wg show wg0 transfer; wg show wg0 endpoints; ip route get 10.66.0.2'
