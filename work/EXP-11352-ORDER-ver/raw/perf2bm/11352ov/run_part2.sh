#!/bin/bash
set -u
DIR=/root/e2e/11352ov
LOGDIR=$DIR/logs2
mkdir -p "$LOGDIR"
EV=$LOGDIR/events.log
ARR=$LOGDIR/arrivals.log
: > "$EV"
: > "$ARR"

ev() {
    printf '%.3f %s %s\n' "$(date +%s.%3N)" "$(date -u +%H:%M:%S.%3N)" "$*" | tee -a "$EV"
}

cat > "$DIR/dns_delay.py" <<'PYEOF'
#!/usr/bin/python3 -u
import socket, struct, threading, time

DELAYS = {
    b"allow.example.com": (2.5, "203.0.113.10"),
    b"slowboot.example.com": (12.0, "203.0.113.10"),
    b"busy.example.com": (3.0, "203.0.113.10"),
}

def parse_qname(data, offset):
    labels = []
    while offset < len(data):
        ln = data[offset]
        if ln == 0:
            return b".".join(labels).lower(), offset + 1
        offset += 1
        labels.append(data[offset:offset+ln])
        offset += ln
    return b"", offset

def handle(sock, data, addr):
    if len(data) < 12:
        return
    tid = data[:2]
    qname, end = parse_qname(data, 12)
    qtype = struct.unpack("!H", data[end:end+2])[0] if end + 4 <= len(data) else 1
    print("%.3f DNS query from %s: %s qtype=%d" % (time.time(), addr, qname.decode("ascii", "replace"), qtype), flush=True)
    delay, ip = DELAYS.get(qname, (0.05, None))
    time.sleep(delay)
    question = data[12:end+4]
    if ip and qtype == 1:
        hdr = tid + struct.pack("!HHHHH", 0x8180, 1, 1, 0, 0)
        ans = b"\xc0\x0c" + struct.pack("!HHIH", 1, 1, 1, 4) + socket.inet_aton(ip)
        resp = hdr + question + ans
    elif ip and qtype == 28:
        hdr = tid + struct.pack("!HHHHH", 0x8180, 1, 0, 0, 0)
        resp = hdr + question
    else:
        hdr = tid + struct.pack("!HHHHH", 0x8183, 1, 0, 0, 0)
        resp = hdr + question
    sock.sendto(resp, addr)
    print("%.3f DNS replied to %s: %s qtype=%d (delay=%.1fs)" % (time.time(), addr, qname.decode("ascii", "replace"), qtype, delay), flush=True)

sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
sock.bind(("0.0.0.0", 53))
print("%.3f DNS responder ready on 0.0.0.0:53" % time.time(), flush=True)
while True:
    data, addr = sock.recvfrom(4096)
    threading.Thread(target=handle, args=(sock, data, addr), daemon=True).start()
PYEOF

# Ensure up, fw1, fw2, c1 are running and clean
qvm-start e2e-11352ov-up >/dev/null 2>&1 || true
qvm-start e2e-11352ov-fw1 >/dev/null 2>&1 || true
qvm-start e2e-11352ov-fw2 >/dev/null 2>&1 || true
qvm-start e2e-11352ov-c1 >/dev/null 2>&1 || true

# Start delayed DNS responder in up, allow UDP 53 into up, set up's resolv.conf + dnat-dns
qvm-run --pass-io -u root e2e-11352ov-up 'cat > /rw/config/dns_delay.py && chmod +x /rw/config/dns_delay.py' < "$DIR/dns_delay.py"
qvm-run --pass-io -u root e2e-11352ov-up '
pkill -f dns_delay.py 2>/dev/null || true
pkill -f up_sniff.py 2>/dev/null || true
nft flush chain ip qubes custom-input
nft add rule ip qubes custom-input iifgroup 2 udp dport 53 accept
printf "nameserver 10.137.0.6\n" > /etc/resolv.conf
/usr/lib/qubes/qubes-setup-dnat-to-ns || true
systemd-run --unit=ver-dns python3 -u /rw/config/dns_delay.py
sleep 0.5
nft list chain ip qubes dnat-dns
' < /dev/null > "$LOGDIR/up-dns-setup.txt" 2>&1

# Flush systemd-resolved caches in fw1 and fw2 and check DNS path works
for fw in e2e-11352ov-fw1 e2e-11352ov-fw2; do
    qvm-run --pass-io -u root "$fw" 'resolvectl flush-caches 2>/dev/null || true; systemctl is-active systemd-resolved 2>/dev/null || true; cat /etc/resolv.conf' < /dev/null > "$LOGDIR/$fw-resolv.txt" 2>&1
done

# Start sniffer in up
qvm-run --pass-io -u root e2e-11352ov-up 'python3 -u /rw/config/up_sniff.py' < /dev/null | python3 -u "$DIR/stamp.py" > "$ARR" &
SNIFF_PID=$!
sleep 1
ev "sniffer started"

# Make sure c1 probe is running
qvm-run --pass-io -u root e2e-11352ov-c1 'pgrep -f c1_probe.py || systemd-run --unit=ver-probe python3 -u /rw/config/c1_probe.py' < /dev/null >/dev/null 2>&1

set_strict_ip() {
    qvm-firewall e2e-11352ov-c1 reset
    qvm-firewall e2e-11352ov-c1 add --before 0 accept dsthost=203.0.113.10 proto=udp dstports=9999
    qvm-firewall e2e-11352ov-c1 del --rule-no 1
    qvm-firewall e2e-11352ov-c1 add drop
}
set_open() {
    qvm-firewall e2e-11352ov-c1 reset
}

# ==========================================================
# SUITE 4b-real: dsthost=allow.example.com (2.5s real resolving DNS!)
# Control (fresh fw2) vs Stale (fw1 with old accept chain)
# ==========================================================
ev "=== SUITE 4b-REAL START ==="
qvm-prefs e2e-11352ov-c1 netvm ""
qvm-shutdown --wait --force e2e-11352ov-fw2
qvm-start e2e-11352ov-fw2
qvm-run --pass-io -u root e2e-11352ov-fw2 'resolvectl flush-caches 2>/dev/null || true' < /dev/null || true

qvm-firewall e2e-11352ov-c1 reset
qvm-firewall e2e-11352ov-c1 add --before 0 accept dsthost=allow.example.com proto=udp dstports=9999
qvm-firewall e2e-11352ov-c1 del --rule-no 1
qvm-firewall e2e-11352ov-c1 add drop
ev "S4b-ctrl-real: switch c1 from none -> FRESH fw2 (dsthost=allow.example.com, 2.5s DNS)"
qvm-prefs e2e-11352ov-c1 netvm e2e-11352ov-fw2
ev "S4b-ctrl-real: qvm-prefs returned rc=$?"
sleep 1.0
qvm-run --pass-io -u root e2e-11352ov-fw2 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/s4b-ctrl-real-during.txt" 2>&1
sleep 4.0
qvm-run --pass-io -u root e2e-11352ov-fw2 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/s4b-ctrl-real-after.txt" 2>&1
ev "S4b-ctrl-real: end"

# Now STALE fw1!
ev "S4b-stale-real: put c1 on fw1 with open rules first"
qvm-prefs e2e-11352ov-c1 netvm e2e-11352ov-fw1
set_open
sleep 2
qvm-run --pass-io -u root e2e-11352ov-fw1 'resolvectl flush-caches 2>/dev/null || true; nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/s4b-stale-real-open.txt" 2>&1
ev "S4b-stale-real: switch c1 to fw2 and tighten rules to dsthost=allow.example.com + drop"
qvm-prefs e2e-11352ov-c1 netvm e2e-11352ov-fw2
qvm-firewall e2e-11352ov-c1 reset
qvm-firewall e2e-11352ov-c1 add --before 0 accept dsthost=allow.example.com proto=udp dstports=9999
qvm-firewall e2e-11352ov-c1 del --rule-no 1
qvm-firewall e2e-11352ov-c1 add drop
sleep 4
ev "S4b-stale-real: switch c1 BACK to STALE fw1 (2.5s DNS resolve!)"
qvm-prefs e2e-11352ov-c1 netvm e2e-11352ov-fw1
ev "S4b-stale-real: qvm-prefs returned rc=$?"
sleep 1.0
qvm-run --pass-io -u root e2e-11352ov-fw1 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/s4b-stale-real-during.txt" 2>&1
sleep 4.0
qvm-run --pass-io -u root e2e-11352ov-fw1 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/s4b-stale-real-after.txt" 2>&1
ev "S4b-stale-real: end"

# ==========================================================
# SUITE 4c-real: NO netvm switch! c1 HALTED -> tighten to slowboot.example.com (12s DNS) + drop -> qvm-start c1 on stale fw1!
# ==========================================================
ev "=== SUITE 4c-REAL START ==="
set_open
sleep 2
qvm-run --pass-io -u root e2e-11352ov-fw1 'resolvectl flush-caches 2>/dev/null || true' < /dev/null || true
ev "S4c-real: halt c1"
qvm-shutdown --wait e2e-11352ov-c1
ev "S4c-real: tighten halted c1 to dsthost=slowboot.example.com (12s DNS) + drop"
qvm-firewall e2e-11352ov-c1 reset
qvm-firewall e2e-11352ov-c1 add --before 0 accept dsthost=slowboot.example.com proto=udp dstports=9999
qvm-firewall e2e-11352ov-c1 del --rule-no 1
qvm-firewall e2e-11352ov-c1 add drop
ev "S4c-real: qvm-start c1 fresh on stale fw1"
qvm-start e2e-11352ov-c1
ev "S4c-real: qvm-start c1 returned rc=$?"
sleep 1.0
qvm-run --pass-io -u root e2e-11352ov-fw1 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/s4c-real-during.txt" 2>&1
sleep 14.0
qvm-run --pass-io -u root e2e-11352ov-fw1 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/s4c-real-after.txt" 2>&1
ev "S4c-real: end"

# ==========================================================
# SUITE 4d-pureip: c1 has PURE IP rules ONLY (no dsthost!), fw1 busy reloading another IP's dsthost=busy.example.com (3s)
# ==========================================================
ev "=== SUITE 4d-PUREIP START ==="
set_open
sleep 2
qvm-prefs e2e-11352ov-c1 netvm e2e-11352ov-fw2
set_strict_ip
sleep 2
# Add a second VM's rule (10.137.0.99) with dsthost=busy.example.com in fw1 QubesDB and trigger a reload right before switching c1 back
qvm-run --pass-io -u root e2e-11352ov-fw1 '
resolvectl flush-caches 2>/dev/null || true
qubesdb-write /qubes-firewall/10.137.0.99/policy drop
qubesdb-write /qubes-firewall/10.137.0.99/0000 "action=accept dsthost=busy.example.com"
' < /dev/null
ev "S4d-pureip: trigger busy reload on fw1 (3s DNS for 10.137.0.99) then switch pure-IP strict c1 back to stale fw1"
qvm-run --pass-io -u root e2e-11352ov-fw1 'qubesdb-write /qubes-firewall/10.137.0.99 ""' < /dev/null
sleep 0.2
qvm-prefs e2e-11352ov-c1 netvm e2e-11352ov-fw1
ev "S4d-pureip: qvm-prefs returned rc=$?"
sleep 1.0
qvm-run --pass-io -u root e2e-11352ov-fw1 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/s4d-during.txt" 2>&1
sleep 4.0
qvm-run --pass-io -u root e2e-11352ov-fw1 'qubesdb-rm /qubes-firewall/10.137.0.99/; nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/s4d-after.txt" 2>&1
ev "S4d-pureip: end"

# ==========================================================
# SUITE 2-poweroff (clean guest poweroff x2)
# ==========================================================
ev "=== SUITE 2-POWEROFF START ==="
set_strict_ip
sleep 1
for run in 1 2; do
    ev "S2-po-$run: poweroff inside fw1"
    qvm-run --pass-io -u root e2e-11352ov-fw1 'systemd-run --no-block poweroff' < /dev/null || true
    for _ in $(seq 1 120); do
        st=$(qvm-ls --raw-data -O STATE e2e-11352ov-fw1 2>/dev/null | tr -d '\n')
        [ "$st" = "Halted" ] && break
        sleep 0.25
    done
    ev "S2-po-$run: fw1 halted (state=$st), starting fw1 again"
    qvm-start e2e-11352ov-fw1
    sleep 3
    ev "S2-po-$run: end"
done

# ==========================================================
# SUITE 5: manual restart (#11352), SIGKILL (row 14), injected failed start (#2248)
# ==========================================================
ev "=== SUITE 5 START ==="
ev "S5-restart: systemctl restart qubes-firewall x3"
for i in 1 2 3; do
    qvm-run --pass-io -u root e2e-11352ov-fw1 'systemctl restart qubes-firewall' < /dev/null
    sleep 1
done
ev "S5-restart: end"

ev "S5-sigkill: kill -9 qubes-firewall x2"
for i in 1 2; do
    qvm-run --pass-io -u root e2e-11352ov-fw1 'pkill -9 -f /usr/bin/qubes-firewall || true' < /dev/null
    sleep 7
done
ev "S5-sigkill: end"

# Injected failed start (#2248) using a systemd drop-in in /run? No, survives reboot only if in /rw or volatile;
# wait: /rw/config/qubes-firewall.d runs AFTER init(). Use /etc/systemd/system/qubes-firewall.service.d on fw1?
# AppVM /etc resets on reboot! Instead, check Python sitecustomize in /usr/local/lib/python3.14/site-packages/ on /rw?
# Wait: AppVM /usr/local IS persistent (/rw/usrlocal)! Let's check or test failed start via systemd unit drop-in or /rw/usrlocal!
ev "S5-failstart: check /usr/local python path in fw1"
qvm-run --pass-io -u root e2e-11352ov-fw1 'python3 -c "import sys; print(sys.path)"' < /dev/null > "$LOGDIR/s5-syspath.txt" 2>&1

# ==========================================================
# SUITE 6: Debian 13 fwdeb (slow start + forced shutdown)
# ==========================================================
ev "=== SUITE 6 DEBIAN-13 START ==="
qvm-start e2e-11352ov-fwdeb >/dev/null 2>&1 || true
qvm-run --pass-io -u root e2e-11352ov-fwdeb 'mkdir -p /rw/config/qubes-firewall.d && cat > /rw/config/qubes-firewall.d/50-ver-slow && chmod +x /rw/config/qubes-firewall.d/50-ver-slow' < "$DIR/slow_hook.sh"
qvm-prefs e2e-11352ov-c1 netvm e2e-11352ov-fwdeb
set_strict_ip
qvm-shutdown --wait --force e2e-11352ov-c1 e2e-11352ov-fwdeb
ev "S6-deb-slow: starting fwdeb in bg"
qvm-start e2e-11352ov-fwdeb > "$LOGDIR/s6-deb-fwstart.txt" 2>&1 &
FW_PID=$!
for _ in $(seq 1 100); do
    if xl domid e2e-11352ov-fwdeb >/dev/null 2>&1; then break; fi
    sleep 0.1
done
FW_ST=$(qvm-ls --raw-data -O STATE e2e-11352ov-fwdeb 2>/dev/null | tr -d '\n')
ev "S6-deb-slow: fwdeb domain exists state=$FW_ST, starting c1"
qvm-start e2e-11352ov-c1
ev "S6-deb-slow: qvm-start c1 returned rc=$?"
wait "$FW_PID"
ev "S6-deb-slow: qvm-start fwdeb returned rc=$?"
sleep 3
qvm-run --pass-io -u root e2e-11352ov-fwdeb 'cat /run/ver-slow-start.log; echo "---journal---"; journalctl -b -o short-iso-precise -u qubes-firewall -u qubes-network --no-pager' < /dev/null > "$LOGDIR/s6-deb-fw.txt" 2>&1 || true
ev "S6-deb-force: qvm-shutdown --force --wait fwdeb"
qvm-shutdown --force --wait e2e-11352ov-fwdeb
ev "S6-deb-force: fwdeb halted"
cp /var/log/xen/console/guest-e2e-11352ov-fwdeb.log "$LOGDIR/console-fwdeb.log" 2>/dev/null || true

ev "=== PART 2 DONE ==="
qvm-run --pass-io -u root e2e-11352ov-up 'journalctl -u ver-dns --no-pager > /tmp/dns.log; cat /tmp/dns.log; systemctl stop ver-dns || true; pkill -f up_sniff.py || true' < /dev/null > "$LOGDIR/up-dns-journal.txt" 2>&1 || true
kill "$SNIFF_PID" 2>/dev/null || true
wait "$SNIFF_PID" 2>/dev/null || true
echo "ALL_PART2_COMPLETE"

