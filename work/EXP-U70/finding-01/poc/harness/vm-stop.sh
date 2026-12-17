#!/bin/bash
VM=$LAB/vm
cd "$VM"
if [ -f qemu.pid ] && kill -0 "$(cat qemu.pid)" 2>/dev/null; then
	./vmssh 'for d in $(xl list | awk "NR>2 {print \$2}"); do xl destroy $d; done' 2>/dev/null
	kill "$(cat qemu.pid)"
	for i in $(seq 1 30); do kill -0 "$(cat qemu.pid)" 2>/dev/null || break; sleep 1; done
fi
rm -f qemu.pid
echo "stopped; qemu processes for this lane: $(pgrep -f 'qemu-system-x86_64 -name test-xen' | wc -l)"
