#!/bin/bash
set -u
L=u36f
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
export XDG_RUNTIME_DIR=/run/user/$(id -u)
systemctl --user stop dom0-mux@$L 2>&1; echo "mux: $(systemctl --user is-active dom0-mux@$L)"
PID=$(cat /srv/e2e/$L/vm/qemu.pid 2>/dev/null)
if [ -n "$PID" ] && tr '\0' ' ' < /proc/$PID/cmdline 2>/dev/null | grep -q -- "-name qubes-$L "; then
  kill "$PID"; for i in $(seq 1 30); do kill -0 "$PID" 2>/dev/null || break; sleep 1; done
  kill -0 "$PID" 2>/dev/null && { echo "still alive, SIGKILL"; kill -9 "$PID"; sleep 2; }
  echo "qemu $PID stopped"
else
  echo "no running qemu for $L (pid file: ${PID:-none})"
fi
pgrep -af "qubes-$L |/srv/e2e/$L/" | grep -v teardown || echo "no process left for $L"
echo "files to remove:"; find /srv/e2e/$L -maxdepth 2 | head -60
rm -rf /srv/e2e/$L
ls -d /srv/e2e/$L 2>&1
sh /srv/e2e/scripts/lab-capacity.sh 14
