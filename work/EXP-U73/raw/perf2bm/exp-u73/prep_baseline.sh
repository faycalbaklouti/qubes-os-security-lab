#!/bin/bash
set -euo pipefail

# Copy local tornet configs to dom0 staging
qvm-run -u root --pass-io e2e-exp-u73-net 'cat /run/exp-u73-tornet/gw_torrc.conf' </dev/null > /root/e2e/exp-u73/gw_torrc.conf
qvm-run -u root --pass-io e2e-exp-u73-net 'cat /run/exp-u73-tornet/sdwdate_50_user.conf' </dev/null > /root/e2e/exp-u73/sdwdate_50_user.conf

# Check existing torrc.d in e2e-exp-u73-gw before shutting down
echo "=== Existing /etc/torrc.d & /usr/local/etc/torrc.d in e2e-exp-u73-gw ==="
qvm-run -u root --pass-io e2e-exp-u73-gw 'ls -la /etc/torrc.d/ /usr/local/etc/torrc.d/ 2>&1 || true; grep -rn "DisableNetwork" /etc/tor/ /etc/torrc.d/ /usr/local/etc/torrc.d/ /usr/share/tor/ 2>&1 || true' </dev/null

# Shut down AppVMs so we can put drop-in test-network configs in the throwaway templates
qvm-shutdown --wait e2e-exp-u73-ws e2e-exp-u73-gw || true

# Configure throwaway templates with local Tor DirAuthority & 3 local onion pools (and DisableNetwork 0 in gw)
qvm-start e2e-exp-u73-gw-tpl
qvm-run -u root --pass-io e2e-exp-u73-gw-tpl 'cat > /etc/torrc.d/99_exp_u73_local.conf && echo "DisableNetwork 0" >> /etc/torrc.d/99_exp_u73_local.conf && chmod 644 /etc/torrc.d/99_exp_u73_local.conf' < /root/e2e/exp-u73/gw_torrc.conf
qvm-run -u root --pass-io e2e-exp-u73-gw-tpl 'cat > /etc/sdwdate.d/50_user.conf && chmod 644 /etc/sdwdate.d/50_user.conf' < /root/e2e/exp-u73/sdwdate_50_user.conf
qvm-shutdown --wait e2e-exp-u73-gw-tpl

qvm-start e2e-exp-u73-ws-tpl
qvm-run -u root --pass-io e2e-exp-u73-ws-tpl 'cat > /etc/sdwdate.d/50_user.conf && chmod 644 /etc/sdwdate.d/50_user.conf' < /root/e2e/exp-u73/sdwdate_50_user.conf
qvm-shutdown --wait e2e-exp-u73-ws-tpl

echo "=== Baseline Arm C0: start e2e-exp-u73-gw and e2e-exp-u73-ws ==="
qvm-start e2e-exp-u73-gw
qvm-start e2e-exp-u73-ws

# Wait up to 90s for both gw and ws sdwdate first_success
for i in $(seq 1 30); do
  gw_fs=$(qvm-run -u root --pass-io e2e-exp-u73-gw 'test -f /run/sdwdate/first_success && echo YES || echo NO' </dev/null 2>/dev/null || echo ERR)
  ws_fs=$(qvm-run -u root --pass-io e2e-exp-u73-ws 'test -f /run/sdwdate/first_success && echo YES || echo NO' </dev/null 2>/dev/null || echo ERR)
  echo "t=$((i*3))s gw_first_success=$gw_fs ws_first_success=$ws_fs"
  if [ "$gw_fs" = "YES" ] && [ "$ws_fs" = "YES" ]; then
    break
  fi
  sleep 3
done

echo "=== C0 GW STATE ==="
qvm-run -u root --pass-io e2e-exp-u73-gw '
echo "boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%s) ($(date -u))"
cat /run/sdwdate/status 2>/dev/null; echo
ls -la /run/sdwdate/ /var/lib/sdwdate/ 2>/dev/null
cat /var/lib/sdwdate/time-replay-protection-utc-unixtime 2>/dev/null; echo
/usr/libexec/helper-scripts/tor_consensus_valid-after.py 2>&1 || true
/usr/libexec/helper-scripts/tor_consensus_valid-until.py 2>&1 || true
journalctl -u tor@default --no-pager -n 15
journalctl -u sdwdate --no-pager -n 30
' </dev/null

echo "=== C0 WS STATE ==="
ONION0=$(awk -F'"' '/SDWDATE_POOL_ZERO/{getline; split($2,a," "); print a[1]}' /root/e2e/exp-u73/sdwdate_50_user.conf)
qvm-run -u root --pass-io e2e-exp-u73-ws "
echo \"boot_id=\$(cat /proc/sys/kernel/random/boot_id) date=\$(date -u +%s) (\$(date -u))\"
cat /run/sdwdate/status 2>/dev/null; echo
ls -la /run/sdwdate/ /var/lib/sdwdate/ 2>/dev/null
cat /var/lib/sdwdate/time-replay-protection-utc-unixtime 2>/dev/null; echo
journalctl -u sdwdate --no-pager -n 25
echo '--- WS curl over Tor (SocksPort 9150) ---'
su - user -c 'curl -sS -D - --max-time 20 --socks5-hostname 127.0.0.1:9150 ${ONION0}' 2>&1 || true
" </dev/null
