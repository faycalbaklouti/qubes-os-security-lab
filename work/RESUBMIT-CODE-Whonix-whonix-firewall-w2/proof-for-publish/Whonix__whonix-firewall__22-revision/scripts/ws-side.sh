#!/bin/bash
## Runs in test-ws as root. usage: ws-side.sh MARKER GATEWAY_IPV4 GATEWAY_LINKLOCAL GATEWAY_MAC
## The Whonix/whonix-firewall#22 workstation checks in one qrexec call: firewall state, two probe phases as user, counters,
## DNS and HTTPS over Tor.
M=$1; GW4=$2; GW6=$3; GWMAC=$4
say() { echo; echo "##### [$(date -u +%FT%T.%3NZ)] $*"; }
u() { echo "[user]\$ $*"; runuser -u user -- "$@" 2>&1; echo "[rc=$?]"; }
say "package and firewall state"
dpkg-query -W -f='${Package} ${Version}\n' whonix-firewall nftables helper-scripts
sha256sum /usr/bin/whonix-workstation-firewall
echo "whonix-firewall: $(systemctl is-active whonix-firewall); $(ls /run/sdwdate/first_success 2>&1)"
journalctl -u whonix-firewall --no-pager -q -o short-iso | grep -E "Running in|OK: Whonix firewall loaded|ERROR" | tail -2
nft list chain inet filter output
say "IPv6 state"
sysctl net.ipv6.conf.all.disable_ipv6 net.ipv6.conf.eth0.disable_ipv6
ip -6 -br addr
say "phase 1: empty IPv6 neighbor cache, probes as user (unicast to the gateway needs neighbor discovery first)"
ip -6 neigh flush dev eth0
echo "neighbor cache after flush: $(ip -6 neigh show dev eth0 | wc -l) entries"
u python3 /run/kit/ws-probe6.py "$M-p1" "$GW4" "$GW6"
ip -6 neigh show dev eth0
say "phase 2: lab setting, a static neighbor entry for the gateway, so unicast IPv6 is sent without neighbor discovery"
ip -6 neigh replace "$GW6" lladdr "$GWMAC" dev eth0 nud permanent
ip -6 neigh show dev eth0
u python3 /run/kit/ws-probe6.py "$M-p2" "$GW4" "$GW6"
ip -6 neigh del "$GW6" dev eth0
say "output chain counters after the probes"
nft list chain inet filter output
say "normal use: DNS and HTTPS over Tor"
u getent ahostsv4 check.torproject.org
u curl --max-time 180 -sS https://check.torproject.org/api/ip
echo
