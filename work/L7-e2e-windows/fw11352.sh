#!/bin/bash
# Lab-only live check for QubesOS/qubes-issues#11352.
# Always restarts qubes-firewall in sys-firewall and resets the test qube.
LOG=/root/fw11352.log
exec >"$LOG" 2>&1
restore() {
  echo "=== restore ==="
  qvm-run -p -u root sys-firewall 'systemctl start qubes-firewall; systemctl is-active qubes-firewall'
  qvm-firewall untrusted reset
  qvm-shutdown --wait --timeout 120 untrusted
  echo FW11352_DONE
}
trap restore EXIT
date -u
rpm -q qubes-core-dom0
qvm-run -p sys-firewall 'rpm -q qubes-core-agent-networking nftables'
xl info | grep -E '^(total_memory|free_memory)'
qvm-firewall untrusted reset
qvm-firewall untrusted del --rule-no 0
qvm-firewall untrusted add action=drop
echo "=== firewall rules for untrusted (dom0) ==="
qvm-firewall untrusted list
qvm-start --skip-if-running untrusted || { echo START_FAILED; exit 1; }
probe() {
  qvm-run -p untrusted 'ping -c2 -W2 <public-ip> >/dev/null 2>&1 && echo "ping <public-ip>: replies" || echo "ping <public-ip>: no reply"; curl -s -m8 -o /dev/null -w "curl http://example.com: HTTP %{http_code}\n" http://example.com || echo "curl http://example.com: failed"'
}
echo "=== A. qubes-firewall running in sys-firewall ==="
qvm-run -p sys-firewall 'systemctl is-active qubes-firewall'
probe
echo "=== B. after 'systemctl stop qubes-firewall' in sys-firewall ==="
qvm-run -p -u root sys-firewall 'systemctl stop qubes-firewall; systemctl is-active qubes-firewall; nft list tables'
probe
echo "=== dom0 still shows these rules for untrusted ==="
qvm-firewall untrusted list
