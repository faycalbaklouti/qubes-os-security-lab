#!/bin/bash
set -u
DIR=/root/e2e/11352ov
LOGDIR=$DIR/logs3
mkdir -p "$LOGDIR"
EV=$LOGDIR/events.log
ARR=$LOGDIR/arrivals.log
: > "$EV"
: > "$ARR"

ev() {
    printf '%.3f %s %s\n' "$(date +%s.%3N)" "$(date -u +%H:%M:%S.%3N)" "$*" | tee -a "$EV"
}

qvm-start e2e-11352ov-up >/dev/null 2>&1 || true
qvm-start e2e-11352ov-fw1 >/dev/null 2>&1 || true
qvm-start e2e-11352ov-fw2 >/dev/null 2>&1 || true
qvm-prefs e2e-11352ov-c1 netvm e2e-11352ov-fw1
qvm-start e2e-11352ov-c1 >/dev/null 2>&1 || true

# Start delayed DNS in up and route 10.139.1.1/2 UDP/TCP:53 to up's 10.137.0.6:53 directly!
qvm-run --pass-io -u root e2e-11352ov-up '
systemctl stop ver-dns 2>/dev/null || true
pkill -f dns_delay.py 2>/dev/null || true
pkill -f up_sniff.py 2>/dev/null || true
nft flush chain ip qubes custom-input
nft add rule ip qubes custom-input iifgroup 2 udp dport 53 accept
nft add rule ip qubes custom-input iifgroup 2 tcp dport 53 accept
nft flush chain ip qubes dnat-dns
nft add rule ip qubes dnat-dns ip daddr 10.139.1.1 udp dport 53 dnat to 10.137.0.6
nft add rule ip qubes dnat-dns ip daddr 10.139.1.2 udp dport 53 dnat to 10.137.0.6
systemd-run --unit=ver-dns python3 -u /rw/config/dns_delay.py
sleep 0.5
nft list chain ip qubes dnat-dns
' < /dev/null > "$LOGDIR/up-dns-setup.txt" 2>&1

# Verify DNS from fw1 actually hits up's delayed DNS responder (and check fw1 dnat-dns/resolv.conf)
qvm-run --pass-io -u root e2e-11352ov-fw1 '
resolvectl flush-caches 2>/dev/null || true
python3 -c "import socket, time; t=time.time(); r=socket.getaddrinfo(\"allow.example.com\", None, socket.AF_INET); print(\"dt=%.2fs res=%s\" % (time.time()-t, r[0][4][0]))"
' < /dev/null > "$LOGDIR/fw1-dns-test.txt" 2>&1
cat "$LOGDIR/fw1-dns-test.txt"

# Start sniffer in up
qvm-run --pass-io -u root e2e-11352ov-up 'python3 -u /rw/config/up_sniff.py' < /dev/null | python3 -u "$DIR/stamp.py" > "$ARR" &
SNIFF_PID=$!
sleep 1
ev "sniffer started"

qvm-run --pass-io -u root e2e-11352ov-c1 'pgrep -f c1_probe.py >/dev/null || systemd-run --unit=ver-probe python3 -u /rw/config/c1_probe.py' < /dev/null >/dev/null 2>&1

set_strict_ip() {
    qvm-firewall e2e-11352ov-c1 reset
    qvm-firewall e2e-11352ov-c1 add --before 0 accept dsthost=203.0.113.10 proto=udp dstports=9999
    qvm-firewall e2e-11352ov-c1 del --rule-no 1
    qvm-firewall e2e-11352ov-c1 add drop
}
set_open() {
    qvm-firewall e2e-11352ov-c1 reset
}
set_strict_host() {
    local h="$1"
    qvm-firewall e2e-11352ov-c1 reset
    qvm-firewall e2e-11352ov-c1 add --before 0 accept "dsthost=$h" proto=udp dstports=9999
    qvm-firewall e2e-11352ov-c1 del --rule-no 1
    qvm-firewall e2e-11352ov-c1 add drop
}

# ==========================================================
# 4b-ctrl: FRESH fw2 (restarted, no stale chain), c1 has dsthost=allow.example.com (2.5s DNS) + drop
# ==========================================================
ev "=== 4b-ctrl: restart fw2 (no stale chain) ==="
qvm-prefs e2e-11352ov-c1 netvm ""
qvm-shutdown --wait --force e2e-11352ov-fw2
qvm-start e2e-11352ov-fw2
qvm-run --pass-io -u root e2e-11352ov-fw2 'resolvectl flush-caches 2>/dev/null || true' < /dev/null || true
set_strict_host allow.example.com
ev "4b-ctrl: switch c1 none -> FRESH fw2 (2.5s DNS)"
qvm-prefs e2e-11352ov-c1 netvm e2e-11352ov-fw2
ev "4b-ctrl: qvm-prefs returned rc=$?"
sleep 1
qvm-run --pass-io -u root e2e-11352ov-fw2 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/4b-ctrl-during.txt" 2>&1
sleep 4
qvm-run --pass-io -u root e2e-11352ov-fw2 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/4b-ctrl-after.txt" 2>&1
ev "4b-ctrl: end"

# ==========================================================
# 4b-stale: STALE fw1 (old accept chain!), switch c1 fw2 (strict) -> stale fw1 (2.5s DNS)
# ==========================================================
ev "=== 4b-stale: put c1 on fw1 with open rules ==="
qvm-prefs e2e-11352ov-c1 netvm e2e-11352ov-fw1
set_open
sleep 2
qvm-run --pass-io -u root e2e-11352ov-fw1 'resolvectl flush-caches 2>/dev/null || true; nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/4b-stale-open.txt" 2>&1
ev "4b-stale: switch c1 to fw2 and set strict dsthost=allow.example.com + drop"
qvm-prefs e2e-11352ov-c1 netvm e2e-11352ov-fw2
set_strict_host allow.example.com
sleep 4
ev "4b-stale: switch c1 BACK to STALE fw1 (2.5s resolving DNS)"
qvm-prefs e2e-11352ov-c1 netvm e2e-11352ov-fw1
ev "4b-stale: qvm-prefs returned rc=$?"
sleep 1
qvm-run --pass-io -u root e2e-11352ov-fw1 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/4b-stale-during.txt" 2>&1
sleep 4
qvm-run --pass-io -u root e2e-11352ov-fw1 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/4b-stale-after.txt" 2>&1
ev "4b-stale: end"

# ==========================================================
# 4c-halted: NO netvm switch! c1 HALTED -> tighten to dsthost=slowboot.example.com (12s DNS) + drop -> qvm-start c1 on stale fw1!
# ==========================================================
ev "=== 4c-halted: open on fw1 then halt c1 ==="
set_open
sleep 2
qvm-run --pass-io -u root e2e-11352ov-fw1 'resolvectl flush-caches 2>/dev/null || true' < /dev/null || true
qvm-shutdown --wait e2e-11352ov-c1
ev "4c-halted: c1 halted; tighten rules to dsthost=slowboot.example.com (12s DNS) + drop"
set_strict_host slowboot.example.com
ev "4c-halted: qvm-start c1 fresh on stale fw1"
qvm-start e2e-11352ov-c1
ev "4c-halted: qvm-start c1 returned rc=$?"
sleep 1
qvm-run --pass-io -u root e2e-11352ov-fw1 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/4c-during.txt" 2>&1
sleep 8
qvm-run --pass-io -u root e2e-11352ov-fw1 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/4c-after.txt" 2>&1
ev "4c-halted: end"

# ==========================================================
# 4d-pureip: c1 has PURE IP rules ONLY (NO dsthost!), fw1 busy resolving 10.137.0.99's busy.example.com (3.0s)
# ==========================================================
ev "=== 4d-pureip: open on fw1, switch to fw2, tighten to PURE IP ==="
set_open
sleep 2
qvm-prefs e2e-11352ov-c1 netvm e2e-11352ov-fw2
set_strict_ip
sleep 2
qvm-run --pass-io -u root e2e-11352ov-fw1 '
resolvectl flush-caches 2>/dev/null || true
qubesdb-write /qubes-firewall/10.137.0.99/policy drop
qubesdb-write /qubes-firewall/10.137.0.99/0000 "action=accept dsthost=busy.example.com"
' < /dev/null
ev "4d-pureip: trigger 3s busy DNS on fw1 (10.137.0.99) then switch PURE-IP strict c1 back to stale fw1"
qvm-run --pass-io -u root e2e-11352ov-fw1 'qubesdb-write /qubes-firewall/10.137.0.99 ""' < /dev/null
sleep 0.2
qvm-prefs e2e-11352ov-c1 netvm e2e-11352ov-fw1
ev "4d-pureip: qvm-prefs returned rc=$?"
sleep 1
qvm-run --pass-io -u root e2e-11352ov-fw1 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/4d-during.txt" 2>&1
sleep 4
qvm-run --pass-io -u root e2e-11352ov-fw1 'qubesdb-rm /qubes-firewall/10.137.0.99/; nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/4d-after.txt" 2>&1
ev "4d-pureip: end"

# ==========================================================
# 6-IPv6: check IPv6 forwarding toggle during start-up and shutdown
# ==========================================================
ev "=== 6-IPv6 START ==="
qvm-shutdown --wait --force e2e-11352ov-c1 e2e-11352ov-fw1 || true
qvm-features e2e-11352ov-up ipv6 1
qvm-features e2e-11352ov-fw1 ipv6 1
qvm-features e2e-11352ov-c1 ipv6 1
qvm-start e2e-11352ov-fw1
qvm-run --pass-io -u root e2e-11352ov-fw1 '
echo "ipv4_fwd=$(cat /proc/sys/net/ipv4/ip_forward)"
echo "ipv6_fwd=$(cat /proc/sys/net/ipv6/conf/all/forwarding)"
echo "qdb_gw6=$(qubesdb-read /qubes-netvm-gateway6 2>&1 || true)"
nft list table ip6 qubes-firewall
' < /dev/null > "$LOGDIR/6-ipv6-state.txt" 2>&1
ev "6-IPv6: checked"

ev "=== PART 3 DONE ==="
qvm-run --pass-io -u root e2e-11352ov-up 'journalctl -u ver-dns -n 40 --no-pager; systemctl stop ver-dns || true; pkill -f up_sniff.py || true' < /dev/null > "$LOGDIR/up-dns-journal.txt" 2>&1 || true
kill "$SNIFF_PID" 2>/dev/null || true
wait "$SNIFF_PID" 2>/dev/null || true
echo "PART3_ALL_COMPLETE"
