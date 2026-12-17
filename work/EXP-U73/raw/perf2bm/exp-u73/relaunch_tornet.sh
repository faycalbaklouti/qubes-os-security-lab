
set -euo pipefail
qvm-run -u root --pass-io e2e-exp-u73-net 'cat > /usr/local/bin/local_tor_net.py && sed -i "s|TOR_BIN = \"/usr/bin/tor\"|TOR_BIN = \"/usr/sbin/tor\"|" /usr/local/bin/local_tor_net.py && chmod +x /usr/local/bin/local_tor_net.py' < /root/e2e/exp-u73/local_tor_net.py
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
for i in \$(seq 1 150); do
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
