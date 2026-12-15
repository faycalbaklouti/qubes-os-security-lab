#!/bin/bash
set -u
L=u36f
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
PID=$(cat /srv/e2e/$L/nbd/qemu-nbd.pid 2>/dev/null)
if [ -n "$PID" ] && tr '\0' ' ' < /proc/$PID/cmdline 2>/dev/null | grep -q -- "--pid-file=/srv/e2e/$L/nbd/qemu-nbd.pid"; then
  kill "$PID"; sleep 2; kill -0 "$PID" 2>/dev/null && echo "qemu-nbd $PID still alive" || echo "qemu-nbd $PID stopped"
else
  echo "no qemu-nbd of $L running (pid file: ${PID:-none})"
fi
ss -ltn | grep ':10836 ' || echo "port 10836 closed"
rm -rf /srv/e2e/$L/nbd /srv/e2e/$L/nbd-serve.sh
mkdir -p /srv/e2e/$L/run /srv/e2e/$L/out /srv/e2e/$L/rpms
ls -la /srv/e2e/$L
