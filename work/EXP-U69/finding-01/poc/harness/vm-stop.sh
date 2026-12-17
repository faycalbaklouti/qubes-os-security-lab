#!/bin/bash
cd /srv/e2e/EXP-U69/lab2
if [ -f qemu.pid ] && kill -0 "$(cat qemu.pid)" 2>/dev/null; then
	timeout 60 ./vmssh 'for d in $(xl list | awk "NR>2 {print \$1}"); do xl destroy $d; done' 2>/dev/null
	kill "$(cat qemu.pid)"
	for i in $(seq 1 30); do kill -0 "$(cat qemu.pid)" 2>/dev/null || break; sleep 1; done
fi
rm -f qemu.pid
echo "stopped; lane qemu processes: $(pgrep -f 'qemu-system-x86_64 -name exp-u69-xen' | wc -l)"
