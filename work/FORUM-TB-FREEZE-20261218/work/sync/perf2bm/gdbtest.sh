#!/bin/bash
set -u
cd /root/e2e/FORUM-TB-FREEZE-20261218
timeout 900 qvm-run --dispvm=e2e-tbf-dbg-dvm -u root -p --no-gui 'bash -s' <<'INNER'
sysctl kernel.yama.ptrace_scope
cat > /root/tbf_stacks.sh <<'EOS'
#!/bin/bash
# usage (root, inside the qube): tbf_stacks.sh [SAMPLES] [GAP_S]
set -u
N=${1:-5}
GAP=${2:-2}
PID=$(pgrep -f 'firefox.real --allow-remote' | head -1)
[ -n "$PID" ] || PID=$(pgrep -x firefox.real | head -1)
echo "pid=$PID uptime=$(cut -d' ' -f1 /proc/uptime) $(grep -E 'State|voluntary' /proc/$PID/task/$PID/status | tr '\n' ' ')"
GDB=(timeout 600 gdb -q -batch -p "$PID" -ex 'set pagination off' -ex 'set print thread-events off'
     -ex 'set print frame-arguments scalars' -ex 'set print entry-values no')
start=$(date +%s)
"${GDB[@]}" -ex 'info threads' -ex 'thread apply all bt 8' 2>&1 | grep -vE '^\[(New LWP|Thread debugging|Inferior)'
echo "first attach took $(( $(date +%s) - start ))s"
for i in $(seq "$N"); do
  echo "=== sample $i $(date -u +%T) cpu_ticks=$(awk '{print $14+$15}' /proc/$PID/task/$PID/stat)"
  "${GDB[@]}" -ex 'thread 1' -ex 'bt 50' -ex 'p $pc' 2>&1 | grep -vE '^\[(New LWP|Thread debugging|Inferior)'
  sleep "$GAP"
done

EOS
su - user -c 'cd ~/.tb/tor-browser/Browser && (HOME=/home/user/.tb/tor-browser/Browser ./firefox.real --headless --allow-remote about:blank > /tmp/tb-headless.log 2>&1 &)'
sleep 25
ls -la /home/user/.tb/tor-browser/Browser/.debug/libxul.so
s=$(date +%s); bash /root/tbf_stacks.sh 1 0 2>&1 | grep -E "pid=|first attach|^#[0-9]|^\\$|Reading|warning" | head -40; echo "total $(( $(date +%s) - s ))s"
free -m | head -2
INNER
