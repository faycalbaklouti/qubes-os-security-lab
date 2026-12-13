#!/bin/sh
# Run as root in the throwaway netvm (normal topology) or in the OpenBSD-like
# gateway qube (flip topology). Gives it the addresses the test talks to and lets
# traffic from the firewall reach the local services.
ip addr add 10.139.1.1/32 dev lo 2>/dev/null
ip addr add 198.51.100.7/32 dev lo 2>/dev/null
nft flush chain ip qubes dnat-dns 2>/dev/null
nft add rule ip qubes custom-input accept 2>/dev/null || nft insert rule ip qubes input accept
pkill -f responder.py; sleep 0.5
setsid python3 /root/responder.py > /root/responder.log 2>&1 < /dev/null &
sleep 1; cat /root/responder.log
