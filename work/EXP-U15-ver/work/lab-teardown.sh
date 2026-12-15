#!/bin/bash
# EXP-U15-ver: tear down the private lab exp-u15-ver-1 and this lane's scratch on the build host. Nothing else.
set -u
D=/srv/e2e/exp-u15-ver-1
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
P=$(cat $D/vm/qemu.pid 2>/dev/null)
if [ -n "$P" ] && tr '\0' ' ' < /proc/$P/cmdline 2>/dev/null | grep -q -- "-name qubes-exp-u15-ver-1 "; then
  kill "$P"; echo "sent TERM to qemu pid $P (qubes-exp-u15-ver-1)"
  for i in $(seq 1 30); do [ -d /proc/$P ] || break; sleep 1; done
  [ -d /proc/$P ] && { kill -9 "$P"; sleep 1; echo "qemu needed KILL"; }
else
  echo "pidfile $P does not point to my lab's qemu; not killing anything"
fi
for pid in $(pgrep -f "/srv/e2e/exp-u15-ver-1/vm/(dom0-ssh.sock|cm.sock)"); do
  c=$(tr '\0' ' ' < /proc/$pid/cmdline 2>/dev/null)
  case "$c" in *"/srv/e2e/exp-u15-ver-1/vm/"*) kill "$pid" && echo "stopped helper $pid: $(echo "$c" | cut -c1-90)";; esac
done
sleep 1
rm -rf "$D" /srv/qubes-lab/runs/EXP-U15-ver
echo "--- after"
echo "processes that mention the lab: $(pgrep -af 'exp-u15-ver-1' | grep -v 'teardown\|pgrep' | wc -l)"
ls -d $D /srv/qubes-lab/runs/EXP-U15-ver 2>&1 | sed 's/^/  /'
echo "other labs still there: $(ls /srv/e2e | tr '\n' ' ')"
echo "other qemu processes still running: $(pgrep -c -f 'qemu-system-x86_64 -name qubes-')"
