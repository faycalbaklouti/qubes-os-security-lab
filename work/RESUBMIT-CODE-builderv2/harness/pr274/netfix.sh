#!/bin/sh
# Runs in dom0: the lab README's fix for lost forwarded traffic (TX scatter-gather off on sys-net's e1000e), then a retest from sys-firewall and the builder qube.
qvm-run -q -p -u root sys-net 'ls -la /rw/config/rc.local.d/ 2>&1 | grep -i sg; ethtool -k eth0 | grep -E "^scatter-gather:"; ethtool -K eth0 sg off; ethtool -k eth0 | grep -E "^scatter-gather:"'
for q in sys-firewall work-qubesos; do
    echo "== $q"
    qvm-run -q -p -u root "$q" 'curl -sS -m 20 -o /dev/null -w "https %{http_code} connect %{time_connect}s total %{time_total}s\n" https://github.com 2>&1'
done
