#!/bin/bash
set -euo pipefail
qvm-run -u root --pass-io e2e-exp-u73-net 'cat /run/exp-u73-tornet/gw_torrc.conf' </dev/null > /root/e2e/exp-u73/gw_torrc.conf
qvm-run -u root --pass-io e2e-exp-u73-net 'cat /run/exp-u73-tornet/sdwdate_50_user.conf' </dev/null > /root/e2e/exp-u73/sdwdate_50_user.conf

ONION0=$(awk -F'"' '/SDWDATE_POOL_ZERO/{getline; split($2,a," "); print a[1]}' /root/e2e/exp-u73/sdwdate_50_user.conf)
ONION1=$(awk -F'"' '/SDWDATE_POOL_ONE/{getline; split($2,a," "); print a[1]}' /root/e2e/exp-u73/sdwdate_50_user.conf)
ONION2=$(awk -F'"' '/SDWDATE_POOL_TWO/{getline; split($2,a," "); print a[1]}' /root/e2e/exp-u73/sdwdate_50_user.conf)

cat > /root/e2e/exp-u73/sdwdate_30_default.conf <<EOF
MAX_FAILURE_RATIO=0.34
SDWDATE_POOL_ZERO=(
    "${ONION0}/a # local-exp-u73-pool0-a"
    "${ONION0}/b # local-exp-u73-pool0-b"
    "${ONION0}/c # local-exp-u73-pool0-c"
)
SDWDATE_POOL_ONE=(
    "${ONION1}/a # local-exp-u73-pool1-a"
    "${ONION1}/b # local-exp-u73-pool1-b"
    "${ONION1}/c # local-exp-u73-pool1-c"
)
SDWDATE_POOL_TWO=(
    "${ONION2}/a # local-exp-u73-pool2-a"
    "${ONION2}/b # local-exp-u73-pool2-b"
    "${ONION2}/c # local-exp-u73-pool2-c"
)
EOF

qvm-run -u root --pass-io e2e-exp-u73-gw 'rm -rf /var/lib/tor/cached-* /var/lib/tor/unverified-* /var/lib/tor/state /var/lib/sdwdate/* /rw/bind-dirs/var/lib/tor/cached-* /rw/bind-dirs/var/lib/tor/unverified-* /rw/bind-dirs/var/lib/tor/state /rw/bind-dirs/var/lib/sdwdate/* 2>/dev/null || true' </dev/null || true
qvm-run -u root --pass-io e2e-exp-u73-ws 'rm -rf /var/lib/sdwdate/* /rw/bind-dirs/var/lib/sdwdate/* 2>/dev/null || true' </dev/null || true
qvm-shutdown --wait e2e-exp-u73-ws e2e-exp-u73-gw || true

qvm-start e2e-exp-u73-gw-tpl
qvm-run -u root --pass-io e2e-exp-u73-gw-tpl 'cat > /etc/torrc.d/99_exp_u73_local.conf && echo "DisableNetwork 0" >> /etc/torrc.d/99_exp_u73_local.conf && chmod 644 /etc/torrc.d/99_exp_u73_local.conf' < /root/e2e/exp-u73/gw_torrc.conf
qvm-run -u root --pass-io e2e-exp-u73-gw-tpl 'rm -f /etc/sdwdate.d/50_user.conf && cat > /etc/sdwdate.d/30_default.conf && chmod 644 /etc/sdwdate.d/30_default.conf' < /root/e2e/exp-u73/sdwdate_30_default.conf
qvm-shutdown --wait e2e-exp-u73-gw-tpl

qvm-start e2e-exp-u73-ws-tpl
qvm-run -u root --pass-io e2e-exp-u73-ws-tpl 'rm -f /etc/sdwdate.d/50_user.conf && cat > /etc/sdwdate.d/30_default.conf && chmod 644 /etc/sdwdate.d/30_default.conf' < /root/e2e/exp-u73/sdwdate_30_default.conf
qvm-shutdown --wait e2e-exp-u73-ws-tpl

qvm-start e2e-exp-u73-gw
qvm-start e2e-exp-u73-ws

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
journalctl -u sdwdate --no-pager -n 15
' </dev/null
echo "=== C0 WS ==="
qvm-run -u root --pass-io e2e-exp-u73-ws "
echo \"ws_boot_id=\$(cat /proc/sys/kernel/random/boot_id) ws_utc=\$(date -u +%s.%N) (\$(date -u))\"
cat /run/sdwdate/status 2>/dev/null; echo
echo \"replay_floor=\$(cat /var/lib/sdwdate/time-replay-protection-utc-unixtime 2>/dev/null || echo none)\"
journalctl -u sdwdate --no-pager -n 15
su - user -c 'curl -sS -D - --max-time 20 --socks5-hostname 127.0.0.1:9150 ${ONION0}/c0' 2>&1 || true
" </dev/null
