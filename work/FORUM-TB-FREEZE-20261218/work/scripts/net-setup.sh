#!/bin/bash
set -u
cd /root/e2e/FORUM-TB-FREEZE-20261218
BID=$(cat /proc/sys/kernel/random/boot_id)
echo "$(date -u +%FT%TZ) FORUM-TB-FREEZE-20261218 START (network for e2e-tbf-gw2): temporary SOCKS5 proxy on dom0 127.0.0.1:1080 (public IPv4 only, scripts/tbf_socks.py) and policy /etc/qubes/policy.d/29-e2e-forum-tb-freeze.policy allowing only e2e-tbf-gw2 -> dom0 qubes.ConnectTCP+1080; no dom0 network configuration change (boot_id $BID)" >> /root/e2e/SWAP.log
nohup setsid python3 scripts/tbf_socks.py 1080 > logs/socks.log 2>&1 < /dev/null &
echo $! > logs/socks.pid
printf '%s\n' '## FORUM-TB-FREEZE-20261218 lab only: Tor upstream for throwaway gateway e2e-tbf-gw2 (removed at lane end)' 'qubes.ConnectTCP +1080 e2e-tbf-gw2 @default allow target=dom0' > /etc/qubes/policy.d/29-e2e-forum-tb-freeze.policy
sleep 1; ss -ltnp | grep 1080
qvm-create --class AppVM --template whonix-gateway-18 --label purple --prop provides_network=True --prop netvm= e2e-tbf-gw2
qvm-prefs e2e-tbf-gw2 kernel 6.18.64-1.fc41
qvm-start e2e-tbf-gw2
