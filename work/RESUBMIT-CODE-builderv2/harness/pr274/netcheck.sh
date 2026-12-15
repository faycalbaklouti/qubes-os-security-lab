#!/bin/sh
# Runs in dom0: why did fetches from github.com fail in the builder qube? Prints the failed fetch log and a few connectivity checks.
S=work-qubesos
qvm-run -q -p -u user $S 'tail -25 ~/e2e-stock-step1.log'
echo "==== network from $S"
qvm-run -q -p -u user $S 'getent hosts github.com; curl -sS -m 25 -o /dev/null -w "https %{http_code} connect %{time_connect}s tls %{time_appconnect}s total %{time_total}s\n" https://github.com 2>&1; timeout 40 git ls-remote https://github.com/QubesOS/qubes-app-linux-img-converter 2>&1 | head -2; ip -br addr; cat /sys/class/net/eth0/mtu'
echo "==== network from sys-net"
qvm-run -q -p -u root sys-net 'curl -sS -m 25 -o /dev/null -w "https %{http_code} connect %{time_connect}s tls %{time_appconnect}s total %{time_total}s\n" https://github.com 2>&1; ip -br addr; for i in /sys/class/net/*/mtu; do echo "$i $(cat $i)"; done'
