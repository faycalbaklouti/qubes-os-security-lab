set -u
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
QP=$(cat /srv/e2e/u51/vm/qemu.pid 2>/dev/null || true)
echo "qemu pid from pidfile: $QP -> $(ps -o args= -p "$QP" 2>/dev/null | cut -c1-60)"
for pid in $(pgrep -f 'mux/master.sh u51$') $(pgrep -f '/srv/e2e/u51/vm/'); do
  a=$(ps -o args= -p $pid 2>/dev/null); case "$a" in *u51*) kill $pid 2>/dev/null && echo "stopped $pid: ${a:0:90}";; esac
done
if [ -n "$QP" ] && ps -o args= -p "$QP" | grep -q 'qemu-system-x86_64 -name qubes-u51 '; then
  kill "$QP"; for i in $(seq 1 30); do kill -0 "$QP" 2>/dev/null || break; sleep 1; done
  kill -0 "$QP" 2>/dev/null && { kill -9 "$QP"; sleep 2; echo "qemu needed SIGKILL"; } || echo "qemu $QP exited"
fi
sleep 2
left=$(ps -eo pid,args | grep -E 'u51' | grep -v -E 'grep|teardown' | cut -c1-120)
echo "u51 processes left: ${left:-none}"
rm -rf /srv/e2e/u51 && echo "removed /srv/e2e/u51: $([ -e /srv/e2e/u51 ] && echo STILL-THERE || echo gone)"
sh /srv/e2e/scripts/lab-capacity.sh 1 2>&1 | tail -1
