#!/bin/bash
set -u
VM=/srv/qubes-lab/runs/completion-20261212/EXP-U70-ver/vm
cd "$VM"
if [ -f qemu.pid ]; then
	pid=$(cat qemu.pid)
	if kill -0 "$pid" 2>/dev/null; then
		kill "$pid" 2>/dev/null || true
		for i in $(seq 1 20); do
			kill -0 "$pid" 2>/dev/null || break
			sleep 0.5
		done
		kill -9 "$pid" 2>/dev/null || true
	fi
	rm -f qemu.pid
fi
