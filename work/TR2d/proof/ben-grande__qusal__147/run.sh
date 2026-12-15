#!/bin/bash
# TR2d: end-to-end run of qusal sys-wireguard items 1 and 3 (ben-grande/qusal#147, fixes in #148)
# Runs as root in dom0 of bare-metal Qubes OS 4.3.2. Uses only throwaway qubes e2e-tr2d-wg / e2e-tr2d-cli.
set -u
D=/root/e2e/TR2d/qusal
WG=e2e-tr2d-wg
CLI=e2e-tr2d-cli
cd "$D" || exit 1
inwg(){ qvm-run --no-gui -q -u root --pass-io -- "$WG" "$1"; }
incli(){ qvm-run --no-gui -q -u root --pass-io -- "$CLI" "$1"; }

echo "=== qusal sys-wireguard end-to-end run, date $(date -u +%FT%TZ)"
echo "stock = ec65bd82b62600d336563e4462609b6831d3f84b (main), pr = 5d329b7a163b64f1c02011f53eee2f5e10adc0e8 (#148 head)"
sha256sum stock.* pr.*
rpm -q qubes-core-dom0 qubes-core-admin-client xen-hypervisor; uname -r
xl info | grep -E '^xen_version'
echo "KSM in dom0: $(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a)"

if ! qvm-check -q "$WG" 2>/dev/null; then
  qvm-create -q --class AppVM --template fedora-44-xfce --label red \
    --property memory=400 --property maxmem=800 --property provides_network=True --property netvm= "$WG"
fi
if ! qvm-check -q "$CLI" 2>/dev/null; then
  qvm-create -q --class AppVM --template fedora-44-xfce --label orange \
    --property memory=400 --property maxmem=600 --property netvm="$WG" "$CLI"
fi
qvm-start -q --skip-if-running "$WG"
qvm-start -q --skip-if-running "$CLI"
CLIIP=$(qvm-prefs "$CLI" ip)
inwg 'rpm -q qubes-core-agent-networking nftables; uname -r'

if [ -z "${ITEM3_ONLY-}" ]; then
echo
echo "################ ITEM 1: qvm-wireguard Endpoint parsing (dom0 script, real qvm-run / qvm-firewall)"
inwg 'mkdir -p /etc/wireguard'
for v in stock pr; do
  for ep in '0.0.0.0/0:1-65535' '[2001:db8::1]:51820' '198.51.100.7:51820'; do
    echo
    echo "----- [$v] sys-wireguard returns: Endpoint = $ep"
    printf '[Interface]\nPrivateKey = AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=\nAddress = 10.66.0.2/32\n\n[Peer]\nPublicKey = BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB=\nAllowedIPs = 0.0.0.0/0\nEndpoint = %s\n' "$ep" \
      | qvm-run --no-gui -q -u user --pass-io -- "$WG" 'cat > /home/user/wireguard.conf'
    qvm-firewall -- "$WG" reset
    echo "\$ qvm-wireguard $WG   ($v)"
    sh "$D/$v.qvm-wireguard" "$WG" 2>&1 | grep -v -e '^Job for wg-quick' -e 'journalctl -xeu' -e '^See "systemctl status'
    echo "rc=${PIPESTATUS[0]}"
    echo "\$ qvm-firewall $WG list"
    qvm-firewall -- "$WG" list
  done
done
qvm-firewall -- "$WG" reset
inwg 'rm -f /home/user/wireguard.conf /etc/wireguard/wireguard.conf'
fi

echo
echo "################ ITEM 3: 50-sys-wireguard-var with no DNS= line (inside the wireguard qube)"
# Stand-in for the WireGuard tunnel: a dummy interface wg0 with a route to 10.201.0.0/24.
inwg 'ip link add wg0 type dummy 2>/dev/null; ip addr add 10.200.0.1/24 dev wg0 2>/dev/null; ip link set wg0 up; ip route replace 10.201.0.0/24 dev wg0; ip -br addr show wg0; ip route show 10.201.0.0/24'
for f in stock.50-sys-wireguard-var pr.50-sys-wireguard-var pr.55-sys-wireguard-tunnel pr.60-sys-wireguard-nat; do
  qvm-run --no-gui -q -u root --pass-io -- "$WG" "cat > /root/$f; chmod 755 /root/$f" < "$D/$f"
done
probe(){
  # count client packets that leave through wg0 (separate counter table, postrouting before source NAT, oifname wg0)
  inwg "nft delete table ip tr2dcount 2>/dev/null; nft add table ip tr2dcount; nft 'add chain ip tr2dcount post { type filter hook postrouting priority 0; policy accept; }'; nft add rule ip tr2dcount post oifname wg0 ip saddr $CLIIP icmp type echo-request counter; nft add rule ip tr2dcount post oifname wg0 ip saddr $CLIIP tcp dport 443 counter; nft add rule ip tr2dcount post oifname wg0 ip saddr $CLIIP udp dport 53 counter"
  echo "\$ (client $CLI, $CLIIP) ping -c3 -W1 10.201.0.5; bash /dev/tcp/10.201.0.5/443 (3 s); 3x UDP to 10.201.0.5:53"
  incli 'ping -c3 -W1 10.201.0.5 >/dev/null 2>&1; timeout 3 bash -c "echo > /dev/tcp/10.201.0.5/443" 2>/dev/null; for i in 1 2 3; do echo q > /dev/udp/10.201.0.5/53; done; sleep 1; true'
  echo "client packets that left the wireguard qube through wg0:"
  inwg "nft list chain ip tr2dcount post | grep counter | sed -e 's/^[[:space:]]*/  /'"
  inwg 'nft delete table ip tr2dcount'
}
echo
echo "----- baseline: no sys-wireguard rules loaded"
probe
for v in stock pr; do
  echo
  echo "----- [$v] /etc/wireguard/wireguard.conf without DNS=, then 50-sys-wireguard-var, 55-sys-wireguard-tunnel, 60-sys-wireguard-nat"
  inwg "printf '[Interface]\nAddress = 10.66.0.2/32\n' > /etc/wireguard/wireguard.conf; /root/$v.50-sys-wireguard-var; echo rc=\$?; echo '\$ cat /var/run/wireguard/dnat.nft'; cat /var/run/wireguard/dnat.nft; nft -f /root/pr.55-sys-wireguard-tunnel && nft -f /root/pr.60-sys-wireguard-nat; echo nft-rc=\$?; echo '\$ nft list chain ip qubes custom-dnat'; nft list chain ip qubes custom-dnat; echo '\$ nft list chain ip qubes custom-forward'; nft list chain ip qubes custom-forward"
  probe
  inwg 'nft flush chain ip qubes custom-dnat; nft flush chain ip6 qubes custom-dnat; nft flush chain ip qubes custom-forward; nft flush chain ip6 qubes custom-forward'
done
echo
echo "=== done $(date -u +%FT%TZ)"
