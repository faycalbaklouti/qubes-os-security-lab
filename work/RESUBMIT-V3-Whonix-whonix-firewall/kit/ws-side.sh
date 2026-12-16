#!/bin/bash
## Runs in the workstation as root. usage: ws-side.sh MARKER GATEWAY_IPV4 GATEWAY_LINKLOCAL GATEWAY_MAC
M=$1; GW4=$2; GW6=$3; GWMAC=$4
say() { echo; echo "##### [$(date -u +%FT%T.%3NZ)] $*"; }
u() { echo "[user]\$ $*"; runuser -u user -- "$@" 2>&1; echo "[rc=$?]"; }
say "package and firewall state"
dpkg-query -W -f='${Package} ${Version}\n' whonix-firewall nftables helper-scripts
sha256sum /usr/bin/whonix-workstation-firewall
echo "whonix-firewall: $(systemctl is-active whonix-firewall); sdwdate: $(ls /run/sdwdate/first_success 2>&1)"
journalctl -u whonix-firewall --no-pager -q -o short-iso | grep -E "Running in|Whonix firewall loaded|ERROR" | tail -2
nft list chain inet filter output
say "IPv6 state (defaults, unchanged)"
sysctl net.ipv6.conf.all.disable_ipv6 net.ipv6.conf.eth0.disable_ipv6
ip -6 -br addr
say "phase 1: empty neighbor cache, probes as user"
ip -6 neigh flush dev eth0
u python3 /run/kit/ws-probe6.py "$M-p1" "$GW4" "$GW6"
ip -6 neigh show dev eth0
say "phase 2: static neighbor entry for the gateway, so unicast IPv6 goes out without neighbor discovery"
ip -6 neigh replace "$GW6" lladdr "$GWMAC" dev eth0 nud permanent
u python3 /run/kit/ws-probe6.py "$M-p2" "$GW4" "$GW6"
ip -6 neigh del "$GW6" dev eth0
say "output chain counters after the probes"
nft list chain inet filter output | grep -E "l4proto|ip protocol|icmpv6|counter packets [0-9]+ bytes [0-9]+ (accept|reject)$" 
say "normal use: DNS and HTTPS over Tor"
u getent ahostsv4 check.torproject.org
u curl --max-time 180 -sS https://check.torproject.org/api/ip
echo
