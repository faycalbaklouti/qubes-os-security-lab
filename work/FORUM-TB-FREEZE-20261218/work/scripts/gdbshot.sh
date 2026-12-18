#!/bin/bash
# One gdb stack of Tor Browser's main thread, started from the menu path in a
# normal disposable of the debug template (ptrace allowed there, debug symbols
# installed). Shows that the gdb route works on this build; run in dom0.
set -u
cd /root/e2e/FORUM-TB-FREEZE-20261218
dvm=${1:-e2e-tbf-dbg-dvm}
out=logs/gdb-healthy-main-thread.txt
disposables() {
    qvm-ls --raw-data --fields name,class,template | awk -F'|' -v t="$dvm" '$2=="DispVM" && $3==t {print $1}' | sort
}
before=$(disposables)
timeout 900 qvm-run --dispvm="$dvm" --service -- qubes.StartApp+janondisttorbrowser >/dev/null 2>&1 &
qpid=$!
disp=""
for _ in $(seq 120); do
    disp=$(comm -13 <(echo "$before") <(disposables) | head -1)
    [ -n "$disp" ] && break
    sleep 1
done
echo "disposable: $disp"
for _ in $(seq 90); do
    timeout 30 qvm-run -q -u root -p "$disp" "pgrep -u user -f 'firefox.real --allow-remote'" >/dev/null 2>&1 && break
    sleep 2
done
sleep 45
qvm-run -u root -p "$disp" 'bash -s' >"$out" 2>&1 <<'INNER'
PID=$(pgrep -u user -f 'firefox.real --allow-remote' | head -1)
echo "Tor Browser $(grep -m1 '^Version=' /home/user/.tb/tor-browser/Browser/application.ini) $(grep -m1 '^BuildID=' /home/user/.tb/tor-browser/Browser/application.ini)"
echo "pid=$PID uptime=$(cut -d' ' -f1 /proc/uptime) kernel.yama.ptrace_scope=$(sysctl -n kernel.yama.ptrace_scope)"
grep -E '^(State|voluntary_ctxt_switches|nonvoluntary_ctxt_switches)' "/proc/$PID/task/$PID/status"
echo "\$ gdb -batch -p $PID -ex 'thread 1' -ex 'bt 30'"
timeout 300 gdb -q -batch -p "$PID" -ex 'set pagination off' -ex 'set print thread-events off' \
    -ex 'set print frame-arguments scalars' -ex 'set print entry-values no' \
    -ex 'thread 1' -ex 'bt 30' 2>&1 | grep -vE '^\[(New LWP|Thread debugging|Inferior)'
INNER
echo "gdb rc=$? lines=$(wc -l <"$out")"
qvm-kill "$disp" >/dev/null 2>&1
wait "$qpid" 2>/dev/null
qvm-ls --raw-list | grep -qx "$disp" && qvm-remove -f "$disp" >/dev/null 2>&1
echo "removed: $disp"
