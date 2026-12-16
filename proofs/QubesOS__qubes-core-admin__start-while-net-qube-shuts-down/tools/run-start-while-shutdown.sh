ev() {
    printf '%.3f %s %s\n' "$(date +%s.%3N)" "$(date -u +%H:%M:%S.%3N)" "$*" | tee -a "$EV"
}

# ==========================================================
# SUITE 3: Finding 1 (start c1 while fw1 shuts down -> qubesd unhandled exception)
# ==========================================================
ev "=== SUITE 3 START ==="
qvm-shutdown --wait --force c1 || true
for d in 0.2 0.5 0.7 0.9 1.1; do
    qvm-start fw1 >/dev/null 2>&1 || true
    sleep 1
    ev "S3-d$d: shutting down fw1, sleeping ${d}s then starting c1"
    qvm-shutdown --force fw1 >/dev/null 2>&1 &
    sleep "$d"
    FW_ST=$(qvm-ls --raw-data -O STATE fw1 2>/dev/null | tr -d '\n')
    ev "S3-d$d: qvm-start c1 (fw1 state=$FW_ST)"
    qvm-start c1 > "$LOGDIR/s3-d$d-c1start.txt" 2>&1
    RC=$?
    ev "S3-d$d: qvm-start c1 rc=$RC out=$(tr '\n' ' ' < "$LOGDIR/s3-d$d-c1start.txt")"
    sleep 2
    qvm-shutdown --wait --force c1 fw1 >/dev/null 2>&1 || true
    ev "S3-d$d: end"
done
journalctl -u qubesd --since "3 minutes ago" --no-pager > "$LOGDIR/s3-qubesd-journal.txt" 2>&1 || true
ev "S3: qubesd active=$(systemctl is-active qubesd)"
