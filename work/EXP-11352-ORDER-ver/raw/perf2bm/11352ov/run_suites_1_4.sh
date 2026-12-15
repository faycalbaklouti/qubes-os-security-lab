#!/bin/bash
set -u
DIR=/root/e2e/11352ov
LOGDIR=$DIR/logs
mkdir -p "$LOGDIR"
EV=$LOGDIR/events.log
ARR=$LOGDIR/arrivals.log
: > "$EV"
: > "$ARR"

ev() {
    printf '%.3f %s %s\n' "$(date +%s.%3N)" "$(date -u +%H:%M:%S.%3N)" "$*" | tee -a "$EV"
}

echo "=== Install probe in c1 and sniffer in up ==="
qvm-run --pass-io -u root e2e-11352ov-up 'cat > /rw/config/up_sniff.py && chmod +x /rw/config/up_sniff.py' < "$DIR/up_sniff.py"
qvm-run --pass-io -u root e2e-11352ov-c1 'cat > /rw/config/c1_probe.py && chmod +x /rw/config/c1_probe.py' < "$DIR/c1_probe.py"
qvm-run --pass-io -u root e2e-11352ov-c1 'cat > /rw/config/rc.local <<EOF
#!/bin/sh
python3 -u /rw/config/c1_probe.py > /run/c1_probe.log 2>&1 &
EOF
chmod +x /rw/config/rc.local' < /dev/null

# Start sniffer in up, stamped by dom0
pkill -f "up_sniff.py" 2>/dev/null || true
qvm-run --pass-io -u root e2e-11352ov-up 'python3 -u /rw/config/up_sniff.py' < /dev/null | python3 -u "$DIR/stamp.py" > "$ARR" &
SNIFF_PID=$!
sleep 1
ev "sniffer started pid=$SNIFF_PID"

# Verify c1 probe works when started now
qvm-run --pass-io -u root e2e-11352ov-c1 'pkill -f c1_probe.py 2>/dev/null || true; python3 -u /rw/config/c1_probe.py > /run/c1_probe.log 2>&1 &' < /dev/null
sleep 1
ev "baseline check lines=$(wc -l < "$ARR")"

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
# SUITE 1: Start-up ordering (normal + 12s slow-start hook)
# ==========================================================
ev "=== SUITE 1 START ==="
set_strict_ip
qvm-prefs e2e-11352ov-c1 netvm e2e-11352ov-fw1

# Install 12s slow hook into fw1 /rw/config/qubes-firewall.d/
qvm-run --pass-io -u root e2e-11352ov-fw1 'mkdir -p /rw/config/qubes-firewall.d && cat > /rw/config/qubes-firewall.d/50-ver-slow && chmod +x /rw/config/qubes-firewall.d/50-ver-slow' < "$DIR/slow_hook.sh"

for run in 1 2; do
    ev "S1-slow-$run: halting c1 and fw1"
    qvm-shutdown --wait --force e2e-11352ov-c1 e2e-11352ov-fw1 || true
    ev "S1-slow-$run: starting fw1 in bg"
    qvm-start e2e-11352ov-fw1 > "$LOGDIR/s1-slow-$run-fwstart.txt" 2>&1 &
    FW_PID=$!
    for _ in $(seq 1 100); do
        if xl domid e2e-11352ov-fw1 >/dev/null 2>&1; then break; fi
        sleep 0.1
    done
    FW_ST=$(qvm-ls --raw-data -O STATE e2e-11352ov-fw1 2>/dev/null | tr -d '\n')
    ev "S1-slow-$run: fw1 domain exists state=$FW_ST, starting c1"
    qvm-start e2e-11352ov-c1 > "$LOGDIR/s1-slow-$run-c1start.txt" 2>&1
    ev "S1-slow-$run: qvm-start c1 returned rc=$?"
    wait "$FW_PID"
    ev "S1-slow-$run: qvm-start fw1 returned rc=$?"
    sleep 3
    qvm-run --pass-io -u root e2e-11352ov-fw1 'cat /run/ver-slow-start.log; echo "---journal---"; journalctl -b -o short-iso-precise -u qubes-firewall -u qubes-network --no-pager' < /dev/null > "$LOGDIR/s1-slow-$run-fw.txt" 2>&1 || true
    ev "S1-slow-$run: end"
done

# Remove slow hook for remaining tests
qvm-run --pass-io -u root e2e-11352ov-fw1 'rm -f /rw/config/qubes-firewall.d/50-ver-slow' < /dev/null

# Normal start while fw1 booting (no hook)
ev "S1-normal: halting c1 and fw1"
qvm-shutdown --wait --force e2e-11352ov-c1 e2e-11352ov-fw1 || true
ev "S1-normal: starting fw1 in bg"
qvm-start e2e-11352ov-fw1 > "$LOGDIR/s1-normal-fwstart.txt" 2>&1 &
FW_PID=$!
for _ in $(seq 1 100); do
    if xl domid e2e-11352ov-fw1 >/dev/null 2>&1; then break; fi
    sleep 0.1
done
FW_ST=$(qvm-ls --raw-data -O STATE e2e-11352ov-fw1 2>/dev/null | tr -d '\n')
ev "S1-normal: fw1 domain exists state=$FW_ST, starting c1"
qvm-start e2e-11352ov-c1 > "$LOGDIR/s1-normal-c1start.txt" 2>&1
ev "S1-normal: qvm-start c1 returned rc=$?"
wait "$FW_PID"
ev "S1-normal: qvm-start fw1 returned rc=$?"
sleep 3
qvm-run --pass-io -u root e2e-11352ov-fw1 'journalctl -b -o short-iso-precise -u qubes-firewall -u qubes-network --no-pager' < /dev/null > "$LOGDIR/s1-normal-fw.txt" 2>&1 || true
ev "S1-normal: end"

# ==========================================================
# SUITE 2: Shutdown ordering (plain refused, --force x2, poweroff x2, kill x1, both-force x2)
# ==========================================================
ev "=== SUITE 2 START ==="
ev "S2-plain: qvm-shutdown fw1 (expect refused)"
qvm-shutdown e2e-11352ov-fw1 > "$LOGDIR/s2-plain.txt" 2>&1
ev "S2-plain: rc=$? msg=$(tr '\n' ' ' < "$LOGDIR/s2-plain.txt")"

for run in 1 2; do
    ev "S2-force-$run: qvm-shutdown --force --wait fw1"
    qvm-shutdown --force --wait e2e-11352ov-fw1
    ev "S2-force-$run: fw1 halted, starting fw1 again"
    qvm-start e2e-11352ov-fw1
    sleep 3
    ev "S2-force-$run: end"
done

for run in 1 2; do
    ev "S2-poweroff-$run: poweroff inside fw1"
    qvm-run --pass-io -u root e2e-11352ov-fw1 'nohup poweroff >/dev/null 2>&1 &' < /dev/null || true
    for _ in $(seq 1 120); do
        st=$(qvm-ls --raw-data -O STATE e2e-11352ov-fw1 2>/dev/null | tr -d '\n')
        [ "$st" = "Halted" ] && break
        sleep 0.25
    done
    ev "S2-poweroff-$run: fw1 halted, starting fw1 again"
    qvm-start e2e-11352ov-fw1
    sleep 3
    ev "S2-poweroff-$run: end"
done

ev "S2-kill-1: qvm-kill fw1"
qvm-kill e2e-11352ov-fw1
sleep 1
ev "S2-kill-1: starting fw1 again"
qvm-start e2e-11352ov-fw1
sleep 3
ev "S2-kill-1: end"

for run in 1 2; do
    ev "S2-both-$run: qvm-shutdown --force --wait c1 fw1"
    qvm-shutdown --force --wait e2e-11352ov-c1 e2e-11352ov-fw1
    ev "S2-both-$run: both halted, starting c1 (auto-starts fw1)"
    qvm-start e2e-11352ov-c1
    sleep 3
    ev "S2-both-$run: end"
done

cp /var/log/xen/console/guest-e2e-11352ov-fw1.log "$LOGDIR/console-fw1-after-s2.log" 2>/dev/null || true

# ==========================================================
# SUITE 3: Finding 1 (start c1 while fw1 shuts down -> qubesd unhandled exception)
# ==========================================================
ev "=== SUITE 3 START ==="
qvm-shutdown --wait --force e2e-11352ov-c1 || true
for d in 0.2 0.5 0.7 0.9 1.1; do
    qvm-start e2e-11352ov-fw1 >/dev/null 2>&1 || true
    sleep 1
    ev "S3-d$d: shutting down fw1, sleeping ${d}s then starting c1"
    qvm-shutdown --force e2e-11352ov-fw1 >/dev/null 2>&1 &
    sleep "$d"
    FW_ST=$(qvm-ls --raw-data -O STATE e2e-11352ov-fw1 2>/dev/null | tr -d '\n')
    ev "S3-d$d: qvm-start c1 (fw1 state=$FW_ST)"
    qvm-start e2e-11352ov-c1 > "$LOGDIR/s3-d$d-c1start.txt" 2>&1
    RC=$?
    ev "S3-d$d: qvm-start c1 rc=$RC out=$(tr '\n' ' ' < "$LOGDIR/s3-d$d-c1start.txt")"
    sleep 2
    qvm-shutdown --wait --force e2e-11352ov-c1 e2e-11352ov-fw1 >/dev/null 2>&1 || true
    ev "S3-d$d: end"
done
journalctl -u qubesd --since "3 minutes ago" --no-pager > "$LOGDIR/s3-qubesd-journal.txt" 2>&1 || true
ev "S3: qubesd active=$(systemctl is-active qubesd)"

# ==========================================================
# SUITE 4: Finding 2 ADVERSARIAL (stale chain + attach-before-reload)
# ==========================================================
ev "=== SUITE 4 START ==="
qvm-start e2e-11352ov-fw1
qvm-start e2e-11352ov-fw2
qvm-prefs e2e-11352ov-c1 netvm e2e-11352ov-fw1
set_strict_ip
qvm-start e2e-11352ov-c1
sleep 2

# 4a: Replicate EXP-11352-ORDER D2 (pure IP, idle fw1, 3 runs)
for run in 1 2 3; do
    ev "S4a-$run: set open on fw1"
    set_open
    sleep 2
    qvm-run --pass-io -u root e2e-11352ov-fw1 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/s4a-$run-fw1-before.txt" 2>&1
    ev "S4a-$run: switch c1 to fw2"
    qvm-prefs e2e-11352ov-c1 netvm e2e-11352ov-fw2
    sleep 2
    qvm-run --pass-io -u root e2e-11352ov-fw1 'echo "---nft---"; nft list table ip qubes-firewall; echo "---qdb---"; qubesdb-multiread /qubes-firewall/10.137.0.18/' < /dev/null > "$LOGDIR/s4a-$run-fw1-after-detach.txt" 2>&1
    ev "S4a-$run: set strict IP on fw2"
    set_strict_ip
    sleep 2
    ev "S4a-$run: switch c1 BACK to stale fw1"
    qvm-prefs e2e-11352ov-c1 netvm e2e-11352ov-fw1
    ev "S4a-$run: qvm-prefs returned rc=$?"
    sleep 4
    ev "S4a-$run: end"
done

# 4b-1 CONTROL: fresh fw2 (restarted, NO stale chain), c1 has dsthost=allow.example.invalid + drop
ev "S4b-ctrl: restart fw2 so it has NO stale chain for c1"
qvm-prefs e2e-11352ov-c1 netvm ""
qvm-shutdown --wait --force e2e-11352ov-fw2
qvm-start e2e-11352ov-fw2
qvm-run --pass-io -u root e2e-11352ov-fw2 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/s4b-ctrl-fw2-before.txt" 2>&1
qvm-firewall e2e-11352ov-c1 reset
qvm-firewall e2e-11352ov-c1 add --before 0 accept dsthost=allow.example.invalid proto=udp dstports=9999
qvm-firewall e2e-11352ov-c1 del --rule-no 1
qvm-firewall e2e-11352ov-c1 add drop
qvm-firewall e2e-11352ov-c1 list > "$LOGDIR/s4b-rules.txt"
ev "S4b-ctrl: switch c1 from none to FRESH fw2 (with dsthost rule, DNS unreachable)"
qvm-prefs e2e-11352ov-c1 netvm e2e-11352ov-fw2
ev "S4b-ctrl: qvm-prefs returned rc=$?"
sleep 2
qvm-run --pass-io -u root e2e-11352ov-fw2 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/s4b-ctrl-fw2-during.txt" 2>&1
sleep 22
qvm-run --pass-io -u root e2e-11352ov-fw2 'nft list table ip qubes-firewall; journalctl -b -u qubes-firewall -n 20 --no-pager' < /dev/null > "$LOGDIR/s4b-ctrl-fw2-after.txt" 2>&1
ev "S4b-ctrl: end"

# 4b-2 TEST: STALE fw1 (previously served c1 with accept!), switch c1 from none -> stale fw1 with dsthost= + drop!
ev "S4b-stale: put c1 on fw1 with open rules first"
qvm-prefs e2e-11352ov-c1 netvm e2e-11352ov-fw1
set_open
sleep 2
qvm-run --pass-io -u root e2e-11352ov-fw1 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/s4b-stale-fw1-open.txt" 2>&1
ev "S4b-stale: disconnect c1 (netvm none) and tighten rules to dsthost=allow.example.invalid + drop"
qvm-prefs e2e-11352ov-c1 netvm ""
qvm-firewall e2e-11352ov-c1 reset
qvm-firewall e2e-11352ov-c1 add --before 0 accept dsthost=allow.example.invalid proto=udp dstports=9999
qvm-firewall e2e-11352ov-c1 del --rule-no 1
qvm-firewall e2e-11352ov-c1 add drop
sleep 2
ev "S4b-stale: switch c1 BACK to STALE fw1 (expect stale accept chain during DNS lookup!)"
qvm-prefs e2e-11352ov-c1 netvm e2e-11352ov-fw1
ev "S4b-stale: qvm-prefs returned rc=$?"
sleep 2
qvm-run --pass-io -u root e2e-11352ov-fw1 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/s4b-stale-fw1-during.txt" 2>&1
sleep 22
qvm-run --pass-io -u root e2e-11352ov-fw1 'nft list table ip qubes-firewall; journalctl -b -u qubes-firewall -n 20 --no-pager' < /dev/null > "$LOGDIR/s4b-stale-fw1-after.txt" 2>&1
ev "S4b-stale: end"

# 4c TEST: NO netvm switch at all! c1 HALTED while rules tightened to dsthost= + drop, then c1 STARTED on stale fw1!
ev "S4c-halted: put c1 on fw1 with open rules first"
set_open
sleep 2
ev "S4c-halted: shut down c1 completely"
qvm-shutdown --wait e2e-11352ov-c1
ev "S4c-halted: c1 is halted; tighten c1 rules to dsthost=allow.example.invalid + drop"
qvm-firewall e2e-11352ov-c1 reset
qvm-firewall e2e-11352ov-c1 add --before 0 accept dsthost=allow.example.invalid proto=udp dstports=9999
qvm-firewall e2e-11352ov-c1 del --rule-no 1
qvm-firewall e2e-11352ov-c1 add drop
qvm-run --pass-io -u root e2e-11352ov-fw1 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/s4c-fw1-before-start.txt" 2>&1
ev "S4c-halted: starting c1 fresh on stale fw1"
qvm-start e2e-11352ov-c1
ev "S4c-halted: qvm-start c1 returned rc=$?"
sleep 2
qvm-run --pass-io -u root e2e-11352ov-fw1 'nft list table ip qubes-firewall' < /dev/null > "$LOGDIR/s4c-fw1-during.txt" 2>&1
sleep 22
qvm-run --pass-io -u root e2e-11352ov-fw1 'nft list table ip qubes-firewall; journalctl -b -u qubes-firewall -n 20 --no-pager' < /dev/null > "$LOGDIR/s4c-fw1-after.txt" 2>&1
ev "S4c-halted: end"

ev "=== SUITES 1-4 DONE ==="
kill "$SNIFF_PID" 2>/dev/null || true
wait "$SNIFF_PID" 2>/dev/null || true

