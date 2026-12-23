#!/bin/sh
set -u

RPC_DIR="<lanes>/qubeswave/trees/r44/qubes-core-agent-linux/qubes-rpc"
TMPDIR="<lanes>/QUBES-HARNESS-BATCH2/work/tmp_10"
rm -rf "$TMPDIR"
mkdir -p "$TMPDIR/bin"

cat > "$TMPDIR/bin/xdg-open" <<'EOF'
#!/bin/sh
exit 0
EOF
cat > "$TMPDIR/bin/qubes-open" <<EOF
#!/bin/sh
exec sh "$RPC_DIR/qubes-open" "\$@"
EOF
chmod +x "$TMPDIR/bin/xdg-open" "$TMPDIR/bin/qubes-open"

export PATH="$TMPDIR/bin:$PATH"

echo "=== Q44-G-0151-02: qubes.OpenURL -> qubes-open -> pidwait -A -f POSIX ERE injection ==="
pidwait --version

python3 -c 'import time; time.sleep(30)' q44_secret_marker_99123 &
MARKER_PID=$!
sleep 0.1

T0=$(python3 -c 'import time; print(time.monotonic())')
printf 'https://example.com/#|nonexistent_marker_99999\n' | timeout 3 sh "$RPC_DIR/qubes.OpenURL" >"$TMPDIR/neg.out" 2>"$TMPDIR/neg.err"
NEG_RC=$?
T1=$(python3 -c 'import time; print(time.monotonic())')
NEG_ELAPSED=$(python3 -c "print(f'{$T1 - $T0:.3f}')")
echo "[ORACLE NEGATIVE] url='https://example.com/#|nonexistent_marker_99999' rc=$NEG_RC elapsed=${NEG_ELAPSED}s"

T2=$(python3 -c 'import time; print(time.monotonic())')
printf 'https://example.com/#|q44_secret_marker_99123\n' | timeout 1.5 sh "$RPC_DIR/qubes.OpenURL" >"$TMPDIR/pos.out" 2>"$TMPDIR/pos.err"
POS_RC=$?
T3=$(python3 -c 'import time; print(time.monotonic())')
POS_ELAPSED=$(python3 -c "print(f'{$T3 - $T2:.3f}')")
echo "[ORACLE POSITIVE] url='https://example.com/#|q44_secret_marker_99123' rc=$POS_RC (124=blocked/timeout) elapsed=${POS_ELAPSED}s"

kill "$MARKER_PID" 2>/dev/null || true
wait "$MARKER_PID" 2>/dev/null || true

T4=$(python3 -c 'import time; print(time.monotonic())')
printf 'https://example.com/#|q44_secret_marker_99123\n' | timeout 3 sh "$RPC_DIR/qubes.OpenURL" >"$TMPDIR/after.out" 2>"$TMPDIR/after.err"
AFTER_RC=$?
T5=$(python3 -c 'import time; print(time.monotonic())')
AFTER_ELAPSED=$(python3 -c "print(f'{$T5 - $T4:.3f}')")
echo "[ORACLE AFTER MARKER EXIT] url='https://example.com/#|q44_secret_marker_99123' rc=$AFTER_RC elapsed=${AFTER_ELAPSED}s"

python3 -c 'import time; time.sleep(30)' "/tmp/src-123456/c++.txt" &
CPP_PID=$!
sleep 0.1
T6=$(python3 -c 'import time; print(time.monotonic())')
timeout 1.5 sh "$RPC_DIR/qubes-open" "/tmp/src-123456/c++.txt" >"$TMPDIR/ere.out" 2>"$TMPDIR/ere.err"
ERE_RC=$?
T7=$(python3 -c 'import time; print(time.monotonic())')
ERE_ELAPSED=$(python3 -c "print(f'{$T7 - $T6:.3f}')")
kill "$CPP_PID" 2>/dev/null || true
wait "$CPP_PID" 2>/dev/null || true
echo "[OPENINVM c++.txt viewer alive] rc=$ERE_RC (0=failed to wait for viewer!) elapsed=${ERE_ELAPSED}s stderr='$(cat "$TMPDIR/ere.err" | tr '\n' ' ')'"

rm -rf "$TMPDIR"

if [ "$NEG_RC" -eq 0 ] && [ "$POS_RC" -eq 124 ] && [ "$AFTER_RC" -eq 0 ] && [ "$ERE_RC" -eq 0 ]; then
    echo "RESULT: REPRODUCED"
    exit 0
else
    echo "RESULT: FAILED"
    exit 1
fi
