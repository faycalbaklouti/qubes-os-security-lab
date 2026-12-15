#!/bin/bash
# C1 second review: QubesOS/qubes-core-admin#1016
# Real qubes.GetDate / qvm-sync-clock scripts (base and PR head) run as real processes against a
# stand-in qubesadmin whose run_service() starts a real child process named "c1-fake-qrexec-client".
# Only the lock file path is rewritten (no /run/qubes on this host).
set -uo pipefail
L=/srv/qubes-lab/runs/completion-20261212/C1-review-fable
R=$L/src/qubes-core-admin
W=$L/work-ca1016
rm -rf "$W"; mkdir -p "$W/stub/qubesadmin" "$W/run"
git -C "$R" rev-parse gh-main pr-1016

cat > "$W/stub/qubesadmin/__init__.py" <<'EOF'
import os, subprocess
from . import exc
class _VM:
    klass = "AppVM"; name = "sys-net"
    def is_running(self): return True
    def run_service(self, service, **kw):
        kw.pop("autostart", None); kw.pop("connect_timeout", None)
        # same defaults as qubesadmin.app.QubesLocal.run_service()
        kw.setdefault("stdin", subprocess.PIPE); kw.setdefault("stdout", subprocess.PIPE); kw.setdefault("stderr", subprocess.PIPE)
        mode = os.environ.get("C1_MODE", "hang")
        # one process, visible in ps as c1-fake-qrexec-client
        if mode == "hang":
            cmd = "exec -a c1-fake-qrexec-client sleep 300"
        elif mode == "partial":
            cmd = "printf 2026-12-12T; exec -a c1-fake-qrexec-client sleep 300"
        else:
            cmd = "sleep %s; date -u -Ins" % os.environ.get("C1_LATENCY", "0.1")
        return subprocess.Popen(["bash", "-c", cmd], **kw)
class Qubes:
    clockvm = _VM()
    def __call__(self): return self
Qubes = Qubes
EOF
cat > "$W/stub/qubesadmin/exc.py" <<'EOF'
class QubesException(Exception): pass
class QubesVMNotRunningError(QubesException): pass
EOF
for ref in gh-main pr-1016 c1-1016-ontop c1-1016-minimal; do
    git -C "$R" show $ref:qubes-rpc/qubes.GetDate | sed "s|/run/qubes/qubes.GetDate.lock|$W/run/qubes.GetDate.lock|" > "$W/GetDate-$ref"; rm -f "$W/run/"*
    git -C "$R" show $ref:qvm-tools/qvm-sync-clock | sed "s|/run/qubes/qvm-sync-clock.lock|$W/run/qvm-sync-clock.lock|" > "$W/sync-clock-$ref"
    python3 -m py_compile "$W/GetDate-$ref" "$W/sync-clock-$ref" && echo "py_compile $ref ok"
done
export PYTHONPATH=$W/stub PYTHONDONTWRITEBYTECODE=1
fake_count() { pgrep -fc '^c1-fake-qrexec-client' || true; }
VARIANTS="gh-main pr-1016 c1-1016-ontop c1-1016-minimal"
cleanup() { { pkill -f '^c1-fake-qrexec-client'; pkill -f "$W/GetDate-"; pkill -f "$W/sync-clock-"; sleep 0.3; wait; } >/dev/null 2>&1; }

echo "== A. hung clockvm, 40 concurrent callers of qubes.GetDate (each stalled dom0 qrexec-client pins 33 gntalloc pages)"
for ref in $VARIANTS; do
    cleanup; rm -f "$W"/a-*.rc
    start=$(date +%s.%N)
    for i in $(seq 40); do ( C1_MODE=hang python3 "$W/GetDate-$ref" nanoseconds >/dev/null 2>"$W/a-$i.err"; echo $? > "$W/a-$i.rc" ) & done
    max=0
    for t in $(seq 30); do sleep 0.5; [ $t = 30 ] && done15=$(ls "$W"/a-*.rc 2>/dev/null | wc -l); n=$(fake_count); [ "$n" -gt "$max" ] && max=$n; done
    done_n=$done15
    echo "$ref: max concurrent stalled qrexec-client stand-ins = $max (x33 pages = $((max*33))); callers finished after 15 s = $done_n/40; still stalled now = $(fake_count); exit codes: $(cat "$W"/a-*.rc 2>/dev/null | sort | uniq -c | tr '\n' ' ')"
    [ -s "$W/a-1.err" ] && echo "   stderr of one caller: $(head -1 "$W/a-1.err")"
    cleanup; wait 2>/dev/null
done

echo "== B. healthy clockvm, N concurrent callers: do all of them still get the time?"
for lat in 0.1 0.3 0.6; do
  for n in 10 30 60; do
    for ref in $VARIANTS; do
        cleanup; rm -f "$W"/b-*.rc "$W"/b-*.out
        start=$(date +%s.%N)
        for i in $(seq $n); do ( C1_MODE=ok C1_LATENCY=$lat python3 "$W/GetDate-$ref" nanoseconds >"$W/b-$i.out" 2>/dev/null; echo $? > "$W/b-$i.rc" ) & done
        wait
        end=$(date +%s.%N)
        ok=$(grep -lE '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9:]{8},[0-9]{9}\+00:00$' "$W"/b-*.out 2>/dev/null | wc -l)
        printf '%-16s clockvm latency %ss, %2d callers: got a valid date = %2d/%d, wall time %.1fs\n' $ref $lat $n $ok $n "$(echo "$end - $start" | bc)"
    done
  done
done

echo "== C. clockvm sends a partial answer and then stalls (qubes.GetDate, 1 caller)"
for ref in $VARIANTS; do
    cleanup
    C1_MODE=partial timeout 15 python3 "$W/GetDate-$ref" nanoseconds >"$W/c.out" 2>"$W/c.err"; rc=$?
    echo "$ref: rc=$rc (124 = still hung after 15 s) stdout='$(cat "$W/c.out")' stderr='$(head -1 "$W/c.err")' leftover stand-ins=$(fake_count)"
done

cat > "$W/asroot.py" <<'EOF'
# runs the unmodified script with os.geteuid() faked to 0 and the two clock-setting commands replaced by a print
import os, runpy, subprocess, sys
os.geteuid = lambda: 0
subprocess.check_call = lambda cmd, **kw: print("WOULD RUN", [c.decode() if isinstance(c, bytes) else c for c in cmd])
runpy.run_path(sys.argv[1], run_name="__main__")
EOF
echo "== D. dom0 qvm-sync-clock against a hung clockvm (geteuid faked to 0, date/hwclock replaced by a print)"
for ref in $VARIANTS; do
    cleanup
    s=$(date +%s.%N)
    C1_MODE=hang timeout 15 python3 "$W/asroot.py" "$W/sync-clock-$ref" >"$W/d.out" 2>"$W/d.err"; rc=$?
    e=$(date +%s.%N)
    printf '%s: rc=%s (124 = still hung after 15 s) after %.1fs, stderr=%s, leftover stand-ins=%s\n' $ref $rc "$(echo "$e - $s" | bc)" "'$(head -1 "$W/d.err")'" "$(fake_count)"
done
echo "-- second qvm-sync-clock while the first one holds the lock (PR head)"
cleanup
( C1_MODE=hang python3 "$W/asroot.py" "$W/sync-clock-pr-1016" 2>/dev/null & ) ; sleep 1.5
C1_MODE=hang python3 "$W/asroot.py" "$W/sync-clock-pr-1016"; echo "second instance rc=$?"
echo "-- healthy clockvm: qvm-sync-clock parses the date and would set the clock"
for ref in $VARIANTS; do C1_MODE=ok python3 "$W/asroot.py" "$W/sync-clock-$ref" 2>&1 | sed "s/^/$ref: /" | cut -c1-150; done
cleanup
echo "== E. lock directory missing (e.g. /run/qubes not there yet): PR head qubes.GetDate"
git -C "$R" show pr-1016:qubes-rpc/qubes.GetDate | sed "s|/run/qubes/qubes.GetDate.lock|$W/no-such-dir/qubes.GetDate.lock|" > "$W/GetDate-nodir"
C1_MODE=ok python3 "$W/GetDate-nodir" nanoseconds 2>&1 | tail -1; echo "rc=${PIPESTATUS[0]}"
cleanup
echo "== done"
