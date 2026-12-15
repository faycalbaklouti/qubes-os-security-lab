#!/bin/bash
# Lane I live check (no qube started): subscribe to admin.Events on qubesd's
# socket as source "lanei-aud" (the same per-event policy filter qubesd applies
# to a real audio qube), change lanei-cli's audiovm, and look at what arrives and
# what dom0 logs.
set -u
POL=/etc/qubes/policy.d/08-lanei-audio-test.policy
W=/tmp/lanei
mkdir -p "$W"
cleanup() {
  rm -f "$POL"
  qvm-remove -q -f lanei-cli >/dev/null 2>&1
  qvm-remove -q -f lanei-aud >/dev/null 2>&1
  rm -rf "$W"
  echo "cleanup: policy file present: $(test -e "$POL" && echo yes || echo no);" \
    "qubes left: $(qvm-ls --raw-list | grep -c '^lanei-')"
}
trap cleanup EXIT
rm -f "$POL"; qvm-remove -q -f lanei-cli >/dev/null 2>&1; qvm-remove -q -f lanei-aud >/dev/null 2>&1

cat > "$W/listen.py" <<'PY'
import socket, sys, time
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.connect("/var/run/qubesd.sock")
s.sendall(b"admin.Events lanei-aud name dom0\0")
s.shutdown(socket.SHUT_WR)
s.settimeout(1)
buf = b""
end = time.time() + float(sys.argv[1])
while time.time() < end:
    try:
        d = s.recv(65536)
    except socket.timeout:
        continue
    if not d:
        break
    buf += d
for rec in buf.split(b"\0\0"):
    f = rec.split(b"\0")
    if b"lanei-cli" in f[:3]:
        print(" ".join(x.decode(errors="replace") for x in f if x))
PY

common='admin.Events * lanei-aud @adminvm allow target=dom0'
deny='admin.Events * lanei-aud @anyvm deny'
r() { echo "admin.Events +$1 lanei-aud @tag:audiovm-lanei-aud allow target=dom0"; }
printf '%s\n' "$common" "$deny" > "$W/A.policy"
printf '%s\n' "$common" "$(r property-set_audiovm)" "$(r property-reset_audiovm)" "$deny" > "$W/B.policy"
printf '%s\n' "$common" "$(r property-pre-set_audiovm)" "$(r property-set_audiovm)" \
  "$(r property-pre-reset_audiovm)" "$(r property-reset_audiovm)" "$deny" > "$W/C.policy"
printf '%s\n' "$(r property-set:audiovm)" > "$W/colon.policy"

echo "== versions"; rpm -q qubes-core-dom0 qubes-core-qrexec-dom0
echo "== qubes-policy-lint, colon form as in the PR head"
qubes-policy-lint "$W/colon.policy"; echo "exit=$?"
for p in A B C; do qubes-policy-lint "$W/$p.policy" || { echo "lint $p failed"; exit 1; }; done
echo "== qubes-policy-lint, underscore forms A B C: exit=0"

qvm-create -q --class AppVM --label red lanei-aud || exit 1
qvm-create -q --class AppVM --label red lanei-cli || exit 1
qvm-tags lanei-cli add audiovm-lanei-aud

for p in A B C; do
  case $p in
    A) d="qusal main: no property rules";;
    B) d="set + reset only";;
    C) d="pre-set, set, pre-reset, reset";;
  esac
  cp "$W/$p.policy" "$POL"; sleep 3
  since=$(date '+%Y-%m-%d %H:%M:%S')
  python3 "$W/listen.py" 14 > "$W/$p.out" 2>&1 &
  lp=$!
  sleep 3
  qvm-prefs lanei-cli audiovm lanei-aud; sleep 1
  qvm-prefs lanei-cli audiovm dom0; sleep 1
  qvm-prefs -D lanei-cli audiovm
  wait $lp
  echo "== phase $p ($d): lanei-cli events delivered to lanei-aud"
  cut -d' ' -f2-3 "$W/$p.out" | sort | uniq -c; echo "-- raw:"; cat "$W/$p.out"
  echo "== phase $p: dom0 journal lines since $since mentioning lanei / denied / error / traceback"
  journalctl -q --since "$since" -o short-iso 2>/dev/null \
    | grep -i -E 'lanei|denied|error|traceback|warning' | grep -v -E 'pam_|sudo' | head -20
  echo "(end phase $p)"
done
