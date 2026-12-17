#!/bin/bash
set -euo pipefail

echo "=== 1. Copy tor + tor-gencert + libevent from e2e-exp-u73-gw to e2e-exp-u73-net ==="
qvm-run -u root --pass-io e2e-exp-u73-gw 'tar -chf - -C / usr/sbin/tor usr/bin/tor-gencert $(ldd /usr/sbin/tor | awk "/libevent/ {sub(\"^/\",\"\",\$3); print \$3}")' </dev/null \
  | qvm-run -u root --pass-io e2e-exp-u73-net 'tar xf - -C / && ldconfig && /usr/sbin/tor --version && /usr/bin/tor-gencert --help 2>&1 | head -n 2'

echo "=== 2. Copy local_tor_net.py into e2e-exp-u73-net ==="
qvm-run -u root --pass-io e2e-exp-u73-net 'cat > /usr/local/bin/local_tor_net.py && sed -i "s|TOR_BIN = \"/usr/bin/tor\"|TOR_BIN = \"/usr/sbin/tor\"|" /usr/local/bin/local_tor_net.py && chmod +x /usr/local/bin/local_tor_net.py' < /root/e2e/exp-u73/local_tor_net.py

echo "=== 3. Allow forwarding/input to 198.51.100.10 in e2e-exp-u73-net nftables ==="
qvm-run -u root --pass-io e2e-exp-u73-net 'bash -s' <<'NFT'
set -e
nft list table ip qubes 2>/dev/null | head -n 40 || true
# Allow e2e-exp-u73-gw (vif+) to reach 198.51.100.10 on local Tor ports in input chain
nft insert rule ip qubes input iifname "vif*" ip daddr 198.51.100.10 tcp dport { 5001-5003, 5011-5013, 7001-7003, 7011-7013 } accept
NFT

echo "=== 4. Start local_tor_net.py in background inside e2e-exp-u73-net ==="
REAL_UTC=$(date -u +%s.%N)
qvm-run -u root --pass-io e2e-exp-u73-net "bash -s" <<INNER
set -e
systemctl stop exp-u73-tornet 2>/dev/null || true
systemctl reset-failed exp-u73-tornet 2>/dev/null || true
pkill -f local_tor_net.py 2>/dev/null || true
pkill -f '/run/exp-u73-tornet' 2>/dev/null || true
rm -rf /run/exp-u73-tornet
systemd-run --unit=exp-u73-tornet --description="EXP-U73 Local Tor Network" \
  /usr/bin/python3 -u /usr/local/bin/local_tor_net.py --real-utc ${REAL_UTC}
for i in \$(seq 1 120); do
  if [ -f /run/exp-u73-tornet/READY ]; then
    echo "TORNET_READY at t=\${i}s"
    break
  fi
  if ! systemctl is-active --quiet exp-u73-tornet; then
    echo "TORNET_FAILED"
    journalctl -u exp-u73-tornet --no-pager -n 80
    exit 1
  fi
  sleep 1
done
journalctl -u exp-u73-tornet --no-pager -n 40
cat /run/exp-u73-tornet/gw_torrc.conf
echo "---"
cat /run/exp-u73-tornet/sdwdate_50_user.conf
INNER
