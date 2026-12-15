#!/bin/bash
LOG=/root/fw11352b.log
exec >"$LOG" 2>&1
restore() {
  qvm-run -p -u root sys-firewall 'systemctl start qubes-firewall; systemctl is-active qubes-firewall'
  qvm-firewall untrusted reset
  qvm-shutdown --wait --timeout 120 untrusted
  echo FW11352B_DONE
}
trap restore EXIT
qvm-firewall untrusted reset
qvm-start --skip-if-running untrusted || exit 1
echo "=== 0. baseline action=accept ==="
qvm-run -p untrusted 'curl -sS -I -m8 http://example.com 2>&1 | head -5'
qvm-firewall untrusted del --rule-no 0
qvm-firewall untrusted add action=drop
echo "=== 1. action=drop, qubes-firewall active ==="
qvm-run -p untrusted 'curl -sS -I -m8 http://example.com 2>&1 | head -5'
echo "=== 2. action=drop, qubes-firewall stopped ==="
qvm-run -p -u root sys-firewall 'systemctl stop qubes-firewall; nft list tables'
qvm-run -p untrusted 'curl -sS -I -m8 http://example.com 2>&1 | head -5'
echo "=== 3. check ip_forward & sys-net tcpdump if failed ==="
qvm-run -p sys-firewall 'cat /proc/sys/net/ipv4/ip_forward'
qvm-run -p untrusted 'cat /etc/resolv.conf; ip -br a; ip r'
