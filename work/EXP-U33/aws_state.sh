#!/bin/bash
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
date -u +%FT%TZ
L=/srv/qubes-lab/runs/completion-20261212/EXP-U33
echo "--- qemu procs for EXP-U33"
ps -eo pid,etimes,rss,cmd --sort=-etimes | grep -i 'EXP-U33' | grep -v grep | cut -c1-400 | head -10
echo "--- buildvm dir"
ls -la --time-style=long-iso $L/buildvm 2>&1
cat $L/buildvm/qemu.log 2>&1 | tail -5
echo "--- port 22433"
ss -ltnp 2>/dev/null | grep -E '22433' || echo "nothing listens on 22433"
echo "--- logs dir"
ls -la --time-style=long-iso $L/logs 2>&1
echo "--- JUDGE-QUEUE"
ls -la /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE 2>&1 | head -20
