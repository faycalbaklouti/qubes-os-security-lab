#!/bin/sh
# Run as root in the throwaway netvm e2e-mf241-net (no uplink). Gives it the
# addresses the test talks to and lets downstream traffic reach local services.
ip addr add 10.139.1.1/32 dev lo 2>/dev/null
ip addr add 198.51.100.7/32 dev lo 2>/dev/null
nft flush chain ip qubes dnat-dns
nft add rule ip qubes custom-input accept
pkill -f responder.py; sleep 0.5
setsid python3 /root/responder.py > /root/responder.log 2>&1 < /dev/null &
sleep 1; cat /root/responder.log
