#!/bin/bash
# remove the private nested lab "u28v" on this host (QEMU process, its ssh master, its directory)
set -u
LAB=u28v; DIR=/srv/e2e/$LAB; VM=$DIR/vm
echo "host=$(hostname) $(date -u +%FT%TZ) load=$(cut -d' ' -f1-3 /proc/loadavg)"
pkill -f "[4]1-f03-oldtemplate" ; pkill -f "[5]1-f05-fwtab"; sleep 1
systemctl --user stop dom0-mux@$LAB; systemctl --user is-active dom0-mux@$LAB
P=$(cat $VM/qemu.pid 2>/dev/null); echo "qemu pid: $P"
if [ -n "$P" ] && grep -q "qubes-$LAB" /proc/$P/cmdline 2>/dev/null; then kill $P; for i in $(seq 1 30); do kill -0 $P 2>/dev/null || break; sleep 1; done; kill -0 $P 2>/dev/null && kill -9 $P; fi
sleep 2
pgrep -af "qubes-$LAB " | cut -c1-80 || echo "no qemu process for $LAB left"
du -sh $DIR 2>/dev/null; rm -rf $DIR; ls -d $DIR 2>&1 | tail -1
ls /srv/e2e/
