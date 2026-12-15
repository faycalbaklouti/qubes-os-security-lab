#!/bin/bash
set -u
DIR=/root/e2e/11352ov
LOGDIR=$DIR/logs4
mkdir -p "$LOGDIR"
EV=$LOGDIR/events.log
ARR=$LOGDIR/arrivals.log
: > "$EV"
: > "$ARR"

ev() {
    printf '%.3f %s %s\n' "$(date +%s.%3N)" "$(date -u +%H:%M:%S.%3N)" "$*" | tee -a "$EV"
}

# Remove IPv6 features from part3 so fw1/fw2/c1 are clean default IPv4 Qubes 4.3.2
qvm-features --unset e2e-11352ov-up ipv6 2>/dev/null || true
qvm-features --unset e2e-11352ov-fw1 ipv6 2>/dev/null || true
qvm-features --unset e2e-11352ov-c1 ipv6 2>/dev/null || true

# Clean fresh boot of fw1 and fw2 (no leftover duplicate chains from S5 sigkill!)
qvm-shutdown --wait --force e2e-11352ov-c1 e2e-11352ov-fw1 e2e-11352ov-fw2 e2e-11352ov-fwdeb >/dev/null 2>&1 || true
qvm-start e2e-11352ov-up >/dev/null 2>&1 || true
qvm-start e2e-11352ov-fw1
qvm-start e2e-11352ov-fw2
qvm-prefs e2e-11352ov-c1 netvm e2e-11352ov-fw1
qvm-firewall e2e-11352ov-c1 reset
qvm-start e2e-11352ov-c1

# Check bind-dirs ordering for F3 (#2248) test
qvm-run --pass-io -u root e2e-11352ov-fw1 'systemctl show qubes-bind-dirs.service -p Before,After; rpm -V qubes-core-agent qubes-core-agent-networking || true' < /dev/null > "$LOGDIR/fw1-env.txt" 2>&1

# Configure clean delayed DNS in up (2.5s allow.example.com, 3.0s busy.example.com, 12.0s slowboot.example.com)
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
' < /dev/null >/dev/null 2>&1

# Start sniffer in up
qvm-run --pass-io -u root e2e-11352ov-up 'python3 -u /rw/config/up_sniff.py' < /dev/null | python3 -u "$DIR/stamp.py" > "$ARR" &
SNIFF_PID=$!
sleep 1
ev "sniffer started"

set_strict_ip() {
    qvm-firewall "$1" reset
    qvm-firewall "$1" add --before 0 accept dsthost=203.0.113.10 proto=udp dstports=9999
    qvm-firewall "$1" del --rule-no 1
    qvm-firewall "$1" add drop
}
set_strict_host() {
    qvm-firewall "$1" reset
    qvm-firewall "$1" add --before 0 accept "dsthost=$2" proto=udp dstports=9999
    qvm-firewall "$1" del --rule-no 1
    qvm-firewall "$1" add drop
}
set_open() {
    qvm-firewall "$1" reset
}

# ==========================================================
# F2-1 CONTROL: FRESH fw2 (never served c1!), switch c1 none -> fw2 with dsthost=allow.example.com (2.5s DNS) + drop
# ==========================================================
ev "=== F2-1 CONTROL (fresh fw2) ==="
qvm-prefs e2e-11352ov-c1 netvm ""
set_strict_host e2e-11352ov-c1 allow.example.com
qvm-run --pass-io -u root e2e-11352ov-fw2 'resolvectl flush-caches 2>/dev/null || true; nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/f2-1-before.txt" 2>&1
ev "F2-1: switch c1 none -> FRESH fw2 (2.5s DNS)"
qvm-prefs e2e-11352ov-c1 netvm e2e-11352ov-fw2
ev "F2-1: qvm-prefs returned rc=$?"
sleep 1
qvm-run --pass-io -u root e2e-11352ov-fw2 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/f2-1-during.txt" 2>&1
sleep 4
qvm-run --pass-io -u root e2e-11352ov-fw2 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/f2-1-after.txt" 2>&1
ev "F2-1: end"

# ==========================================================
# F2-2 STALE fw1 (netvm switch back, 2.5s resolving DNS)
# ==========================================================
ev "=== F2-2 STALE fw1 (netvm switch back, 2.5s resolving DNS) ==="
qvm-prefs e2e-11352ov-c1 netvm e2e-11352ov-fw1
set_open e2e-11352ov-c1
sleep 2
qvm-run --pass-io -u root e2e-11352ov-fw1 'resolvectl flush-caches 2>/dev/null || true; nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/f2-2-fw1-open.txt" 2>&1
ev "F2-2: move c1 to fw2 and tighten to dsthost=allow.example.com + drop"
qvm-prefs e2e-11352ov-c1 netvm e2e-11352ov-fw2
set_strict_host e2e-11352ov-c1 allow.example.com
sleep 4
qvm-run --pass-io -u root e2e-11352ov-fw1 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/f2-2-fw1-while-away.txt" 2>&1
ev "F2-2: switch c1 BACK to STALE fw1"
qvm-prefs e2e-11352ov-c1 netvm e2e-11352ov-fw1
ev "F2-2: qvm-prefs returned rc=$?"
sleep 1
qvm-run --pass-io -u root e2e-11352ov-fw1 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/f2-2-fw1-during.txt" 2>&1
sleep 4
qvm-run --pass-io -u root e2e-11352ov-fw1 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/f2-2-fw1-after.txt" 2>&1
ev "F2-2: end"

# ==========================================================
# F2-3 STALE fw1 (PURE IP strict rules ONLY on c1; fw1 busy resolving another IP's 3.0s DNS!)
# ==========================================================
ev "=== F2-3 STALE fw1 (PURE-IP c1, fw1 busy 3.0s) ==="
set_open e2e-11352ov-c1
sleep 2
qvm-prefs e2e-11352ov-c1 netvm e2e-11352ov-fw2
set_strict_ip e2e-11352ov-c1
sleep 2
qvm-run --pass-io -u root e2e-11352ov-fw1 '
resolvectl flush-caches 2>/dev/null || true
qubesdb-write /qubes-firewall/10.137.0.99/policy drop
qubesdb-write /qubes-firewall/10.137.0.99/0000 "action=accept dsthost=busy.example.com"
' < /dev/null
ev "F2-3: trigger 3.0s DNS for 10.137.0.99 on fw1, then switch PURE-IP strict c1 back to fw1"
qvm-run --pass-io -u root e2e-11352ov-fw1 'qubesdb-write /qubes-firewall/10.137.0.99 ""' < /dev/null
sleep 0.2
qvm-prefs e2e-11352ov-c1 netvm e2e-11352ov-fw1
ev "F2-3: qvm-prefs returned rc=$?"
sleep 1
qvm-run --pass-io -u root e2e-11352ov-fw1 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/f2-3-fw1-during.txt" 2>&1
sleep 5
qvm-run --pass-io -u root e2e-11352ov-fw1 'qubesdb-rm /qubes-firewall/10.137.0.99/; nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/f2-3-fw1-after.txt" 2>&1
ev "F2-3: end"

# ==========================================================
# F2-4 STALE fw1 (NO netvm switch! c1 HALTED -> tightened to dsthost=slowboot.example.com + drop -> qvm-start c1)
# ==========================================================
ev "=== F2-4 STALE fw1 (HALTED c1, no netvm switch) ==="
set_open e2e-11352ov-c1
sleep 2
qvm-shutdown --wait e2e-11352ov-c1
set_strict_host e2e-11352ov-c1 slowboot.example.com
qvm-run --pass-io -u root e2e-11352ov-fw1 'resolvectl flush-caches 2>/dev/null || true; nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/f2-4-fw1-before.txt" 2>&1
ev "F2-4: qvm-start halted c1 (strict dsthost=slowboot.example.com + drop) on stale fw1"
qvm-start e2e-11352ov-c1
ev "F2-4: qvm-start c1 returned rc=$?"
sleep 1
qvm-run --pass-io -u root e2e-11352ov-fw1 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/f2-4-fw1-during.txt" 2>&1
sleep 4
ev "F2-4: end"

# Wait for slowboot DNS retries in fw1 to clear by restarting fw1 cleanly before F2-5!
qvm-shutdown --wait --force e2e-11352ov-c1 e2e-11352ov-fw1
qvm-start e2e-11352ov-fw1

# ==========================================================
# F2-5 STALE fw1 via DELETED QUBE qid/IP REUSE (brand-new qube that NEVER had accept rules!)
# ==========================================================
ev "=== F2-5 DELETED QUBE qid REUSE ==="
for q in e2e-11352ov-old e2e-11352ov-new; do
    if qvm-check "$q" >/dev/null 2>&1; then qvm-kill "$q" 2>/dev/null || true; qvm-remove -f "$q" 2>/dev/null || true; fi
done
qvm-create --class AppVM --template fedora-44-xfce --label red e2e-11352ov-old
qvm-prefs e2e-11352ov-old netvm e2e-11352ov-fw1
qvm-prefs e2e-11352ov-old memory 600
qvm-prefs e2e-11352ov-old maxmem 800
OLD_IP=$(qvm-prefs e2e-11352ov-old ip)
OLD_QID=$(qvm-prefs e2e-11352ov-old qid)
qvm-start e2e-11352ov-old
sleep 2
qvm-shutdown --wait e2e-11352ov-old
qvm-remove -f e2e-11352ov-old
qvm-run --pass-io -u root e2e-11352ov-fw1 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/f2-5-fw1-after-delete.txt" 2>&1
ev "F2-5: deleted old qube (qid=$OLD_QID ip=$OLD_IP); creating brand-new qube"
qvm-create --class AppVM --template fedora-44-xfce --label green e2e-11352ov-new
qvm-prefs e2e-11352ov-new netvm e2e-11352ov-fw1
qvm-prefs e2e-11352ov-new memory 600
qvm-prefs e2e-11352ov-new maxmem 800
NEW_IP=$(qvm-prefs e2e-11352ov-new ip)
NEW_QID=$(qvm-prefs e2e-11352ov-new qid)
ev "F2-5: created new qube (qid=$NEW_QID ip=$NEW_IP); first boot with netvm=none to install probe, then strict rules"
qvm-prefs e2e-11352ov-new netvm ""
qvm-start e2e-11352ov-new
qvm-run --pass-io -u root e2e-11352ov-new 'cat > /rw/config/c1_probe.py && chmod +x /rw/config/c1_probe.py' < "$DIR/c1_probe.py"
qvm-run --pass-io -u root e2e-11352ov-new 'cat > /rw/config/rc.local <<EOF
#!/bin/sh
python3 -u /rw/config/c1_probe.py > /run/c1_probe.log 2>&1 &
EOF
chmod +x /rw/config/rc.local' < /dev/null
qvm-shutdown --wait e2e-11352ov-new
# Now set strict dsthost=allow.example.com + drop BEFORE ever connecting new qube to fw1!
set_strict_host e2e-11352ov-new allow.example.com
qvm-prefs e2e-11352ov-new netvm e2e-11352ov-fw1
# Start new qube with netvm=none first? No, connect running new qube from none -> fw1 OR start with slowboot!
qvm-prefs e2e-11352ov-new netvm ""
qvm-start e2e-11352ov-new
sleep 1
qvm-run --pass-io -u root e2e-11352ov-fw1 'resolvectl flush-caches 2>/dev/null || true' < /dev/null || true
ev "F2-5: connect brand-new strict qube (ip=$NEW_IP, NEVER had accept!) to fw1 (2.5s resolving DNS)"
qvm-prefs e2e-11352ov-new netvm e2e-11352ov-fw1
ev "F2-5: qvm-prefs returned rc=$?"
sleep 1
qvm-run --pass-io -u root e2e-11352ov-fw1 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/f2-5-fw1-during.txt" 2>&1
sleep 4
qvm-run --pass-io -u root e2e-11352ov-fw1 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/f2-5-fw1-after.txt" 2>&1
ev "F2-5: end"

qvm-kill e2e-11352ov-new 2>/dev/null || true
qvm-remove -f e2e-11352ov-new 2>/dev/null || true

ev "=== PART 4 DONE ==="
qvm-run --pass-io -u root e2e-11352ov-up 'journalctl -u ver-dns -n 50 --no-pager; systemctl stop ver-dns || true; pkill -f up_sniff.py || true' < /dev/null > "$LOGDIR/up-dns-journal.txt" 2>&1 || true
kill "$SNIFF_PID" 2>/dev/null || true
wait "$SNIFF_PID" 2>/dev/null || true
echo "PART4_ALL_COMPLETE"
