#!/bin/sh
# Runs in dom0: locate where traffic from the builder qube stops (firewall rules, sys-firewall forwarding).
for q in work-qubesos qubes-builder-dvm; do echo "== qvm-firewall $q"; qvm-firewall "$q" list; echo "netvm: $(qvm-prefs "$q" netvm)"; done
echo "== sys-firewall"
qvm-run -q -p -u root sys-firewall 'curl -sS -m 20 -o /dev/null -w "https %{http_code} connect %{time_connect}s total %{time_total}s\n" https://github.com 2>&1; sysctl net.ipv4.ip_forward; nft list ruleset 2>/dev/null | grep -n -E "10.137.0.24|policy|chain (forward|qbs|custom)" | head -20'
echo "== sys-net forwarding"
qvm-run -q -p -u root sys-net 'sysctl net.ipv4.ip_forward; nft list ruleset 2>/dev/null | grep -n -E "masquerade|chain postrouting|policy" | head -10'
