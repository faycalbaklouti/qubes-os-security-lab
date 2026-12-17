#!/bin/bash
set -euo pipefail
ONION0=$(awk -F'"' '/SDWDATE_POOL_ZERO/{getline; split($2,a," "); print a[1]}' /root/e2e/exp-u73/sdwdate_50_user.conf)

qvm-kill e2e-exp-u73-ws 2>/dev/null || true
qvm-kill e2e-exp-u73-gw 2>/dev/null || true
sleep 2

qvm-start e2e-exp-u73-gw
qvm-run -u root --pass-io e2e-exp-u73-gw '
systemctl stop sdwdate tor@default || true
rm -rf /var/lib/tor/cached-* /var/lib/tor/unverified-* /var/lib/tor/state /var/lib/sdwdate/* /run/sdwdate/*
systemctl start tor@default
systemctl start sdwdate
' </dev/null

qvm-start e2e-exp-u73-ws
qvm-run -u root --pass-io e2e-exp-u73-ws '
systemctl stop sdwdate || true
rm -rf /var/lib/sdwdate/* /run/sdwdate/*
systemctl start sdwdate
' </dev/null

for i in $(seq 1 30); do
  gw_fs=$(qvm-run -u root --pass-io e2e-exp-u73-gw 'test -f /run/sdwdate/first_success && echo YES || echo NO' </dev/null 2>/dev/null || echo ERR)
  ws_fs=$(qvm-run -u root --pass-io e2e-exp-u73-ws 'test -f /run/sdwdate/first_success && echo YES || echo NO' </dev/null 2>/dev/null || echo ERR)
  echo "t=$((i*3))s gw_first_success=$gw_fs ws_first_success=$ws_fs"
  if [ "$gw_fs" = "YES" ] && [ "$ws_fs" = "YES" ]; then
    break
  fi
  sleep 3
done

echo "=== C0 DOM0 ==="
echo "dom0_utc=$(date -u +%s.%N) ($(date -u))"
echo "=== C0 GW ==="
qvm-run -u root --pass-io e2e-exp-u73-gw '
echo "gw_boot_id=$(cat /proc/sys/kernel/random/boot_id) gw_utc=$(date -u +%s.%N) ($(date -u))"
cat /run/sdwdate/status 2>/dev/null; echo
echo "replay_floor=$(cat /var/lib/sdwdate/time-replay-protection-utc-unixtime 2>/dev/null || echo none)"
echo "valid_after=$(/usr/libexec/helper-scripts/tor_consensus_valid-after.py 2>&1 || true)"
echo "valid_until=$(/usr/libexec/helper-scripts/tor_consensus_valid-until.py 2>&1 || true)"
echo "circuit=$(/usr/bin/tor-circuit-established-check 2>&1 || true)"
journalctl -u sdwdate --no-pager -n 25
' </dev/null
echo "=== C0 WS ==="
qvm-run -u root --pass-io e2e-exp-u73-ws "
echo \"ws_boot_id=\$(cat /proc/sys/kernel/random/boot_id) ws_utc=\$(date -u +%s.%N) (\$(date -u))\"
cat /run/sdwdate/status 2>/dev/null; echo
echo \"replay_floor=\$(cat /var/lib/sdwdate/time-replay-protection-utc-unixtime 2>/dev/null || echo none)\"
journalctl -u sdwdate --no-pager -n 20
su - user -c 'curl -sS -D - --max-time 20 --socks5-hostname 127.0.0.1:9150 ${ONION0}/c0' 2>&1 || true
" </dev/null
