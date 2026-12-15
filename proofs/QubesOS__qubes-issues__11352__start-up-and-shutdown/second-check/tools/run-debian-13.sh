ev() {
    printf '%.3f %s %s\n' "$(date +%s.%3N)" "$(date -u +%H:%M:%S.%3N)" "$*" | tee -a "$EV"
}

set_strict_ip() {
    qvm-firewall c1 reset
    qvm-firewall c1 add --before 0 accept dsthost=203.0.113.10 proto=udp dstports=9999
    qvm-firewall c1 del --rule-no 1
    qvm-firewall c1 add drop
}

# ==========================================================
# SUITE 6: Debian 13 fwdeb (slow start + forced shutdown)
# ==========================================================
ev "=== SUITE 6 DEBIAN-13 START ==="
qvm-start fwdeb >/dev/null 2>&1 || true
qvm-run --pass-io -u root fwdeb 'mkdir -p /rw/config/qubes-firewall.d && cat > /rw/config/qubes-firewall.d/50-ver-slow && chmod +x /rw/config/qubes-firewall.d/50-ver-slow' < "$DIR/slow_hook.sh"
qvm-prefs c1 netvm fwdeb
set_strict_ip
qvm-shutdown --wait --force c1 fwdeb
ev "S6-deb-slow: starting fwdeb in bg"
qvm-start fwdeb > "$LOGDIR/s6-deb-fwstart.txt" 2>&1 &
FW_PID=$!
for _ in $(seq 1 100); do
    if xl domid fwdeb >/dev/null 2>&1; then break; fi
    sleep 0.1
done
FW_ST=$(qvm-ls --raw-data -O STATE fwdeb 2>/dev/null | tr -d '\n')
ev "S6-deb-slow: fwdeb domain exists state=$FW_ST, starting c1"
qvm-start c1
ev "S6-deb-slow: qvm-start c1 returned rc=$?"
wait "$FW_PID"
ev "S6-deb-slow: qvm-start fwdeb returned rc=$?"
sleep 3
qvm-run --pass-io -u root fwdeb 'cat /run/ver-slow-start.log; echo "---journal---"; journalctl -b -o short-iso-precise -u qubes-firewall -u qubes-network --no-pager' < /dev/null > "$LOGDIR/s6-deb-fw.txt" 2>&1 || true
ev "S6-deb-force: qvm-shutdown --force --wait fwdeb"
qvm-shutdown --force --wait fwdeb
ev "S6-deb-force: fwdeb halted"
cp /var/log/xen/console/guest-fwdeb.log "$LOGDIR/console-fwdeb.log" 2>/dev/null || true
