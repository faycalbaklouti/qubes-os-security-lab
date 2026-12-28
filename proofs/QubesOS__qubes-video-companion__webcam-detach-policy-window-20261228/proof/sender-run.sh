#!/bin/bash
# usage: sender-run.sh TREE   (run inside "unshare -m"; mounts a private tmpfs on /run/qubes)
TREE=$1; P=$(dirname "$(readlink -f "$0")")
mount -t tmpfs tmpfs /run/qubes && chmod 2770 /run/qubes
export QDB_LOG=$(mktemp)
trap 'rm -f "$QDB_LOG" "$QDB_LOG.before" "$P/p1.out"' EXIT
state() {
  echo "   pidfile:   $(cat /run/qubes/qvc-webcam-dev-video0 2>/dev/null || echo '(absent)')"
  echo "   connected-to now: $(python3 - <<'PY'
import json, os
last = None
for line in open(os.environ["QDB_LOG"]):
    pid, key, val = json.loads(line)
    if key.endswith("connected-to"):
        last = val
print(repr(last))
PY
)"
}
echo "tree: $(git -C "$TREE" rev-parse --short HEAD 2>/dev/null || echo archive) $(git -C "$TREE" status --porcelain 2>/dev/null | wc -l) dirty files"

echo "== A: normal single attach, then qvc.WebcamDetach"
python3 "$P/fake-webcam.py" "$TREE" work 60 > "$P/p1.out" 2>&1 & P1=$!
until grep -q streaming "$P/p1.out"; do sleep 0.1; done; cat "$P/p1.out"
state
sh "$TREE/qubes-rpc/services/qvc.WebcamDetach" dev-video0; echo "   qvc.WebcamDetach exit $?"
wait $P1; echo "   stream process exit $?"
state

echo "== B: second qvc.Webcam call while the first one is streaming"
python3 "$P/fake-webcam.py" "$TREE" work 60 > "$P/p1.out" 2>&1 & P1=$!
until grep -q streaming "$P/p1.out"; do sleep 0.1; done; cat "$P/p1.out"
: > "$QDB_LOG.before"; cp "$QDB_LOG" "$QDB_LOG.before"
echo "   second call:"
python3 "$P/fake-webcam.py" "$TREE" other 0.3 2>&1 | sed 's/^/     /'; echo "     exit ${PIPESTATUS[0]}"
state
kill -0 $P1 2>/dev/null && echo "   first stream still running: yes" || echo "   first stream still running: no"
echo "   qvc.WebcamDetach:"
sh "$TREE/qubes-rpc/services/qvc.WebcamDetach" dev-video0; echo "     exit $?"
for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do kill -0 $P1 2>/dev/null || break; sleep 0.1; done
kill -0 $P1 2>/dev/null && echo "   first stream still running after detach: YES (detach failed)" || echo "   first stream still running after detach: no"
kill $P1 2>/dev/null; wait $P1 2>/dev/null
state

echo "== C: qvc.WebcamDetach while the notification is still showing (SIGTERM before the tray icon exists)"
: > "$QDB_LOG"
NOTIFY_DELAY=2 python3 "$P/fake-webcam.py" "$TREE" work 60 > "$P/p1.out" 2>&1 & P1=$!
until [ -s /run/qubes/qvc-webcam-dev-video0 ] || ! kill -0 $P1 2>/dev/null; do sleep 0.02; done
state
echo "   qvc.WebcamDetach right now:"
sh "$TREE/qubes-rpc/services/qvc.WebcamDetach" dev-video0; echo "     exit $?"
wait $P1; echo "   stream process exit $? (143 = killed by SIGTERM, 0 = exited through its cleanup)"
state
