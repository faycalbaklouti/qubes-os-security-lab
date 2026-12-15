#!/bin/bash
D=/srv/e2e/exp-u15-ver-1
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
P=$(cat $D/vm/qemu.pid 2>/dev/null); echo "pidfile: $P"
[ -n "$P" ] && tr '\0' ' ' < /proc/$P/cmdline | cut -c1-400; echo
echo "--- processes that mention the lab name"
pgrep -af "exp-u15-ver" | grep -v "lab-inspect\|pgrep" | cut -c1-220
echo "--- lab dir"; du -sh $D 2>/dev/null; ls $D | tr '\n' ' '; echo
echo "--- my other dirs on this host"; du -sh /srv/qubes-lab/runs/EXP-U15-ver 2>/dev/null; ls /srv/qubes-lab/runs/EXP-U15-ver 2>/dev/null | tr '\n' ' '; echo
echo "--- other labs (not mine, untouched)"; ls /srv/e2e | tr '\n' ' '; echo
echo "--- podman containers of mine still running"; podman ps --format '{{.ID}} {{.Image}} {{.Command}}' 2>/dev/null | head -5
ls /tmp | grep -i "exp-u15-ver" | head
