#!/bin/bash
# Lab host: stop and remove this lane's two private labs and its helper processes.
# Touches only adv20a, adv20b and /srv/qubes-lab/runs/ADV20-REMOTEVM.
set -u
echo "host boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
for LAB in adv20a adv20b; do
    VM=/srv/e2e/$LAB/vm
    pkill -f "mux/master.sh $LAB"
    pkill -f "/srv/e2e/$LAB/vm/mux/ssh_config"
    if [ -f "$VM/qemu.pid" ]; then
        PID=$(cat "$VM/qemu.pid")
        if grep -q "qubes-$LAB" "/proc/$PID/cmdline" 2> /dev/null; then
            kill "$PID"
            for _ in $(seq 1 30); do kill -0 "$PID" 2> /dev/null || break; sleep 1; done
            kill -0 "$PID" 2> /dev/null && kill -9 "$PID"
        fi
    fi
    rm -rf "/srv/e2e/$LAB"
done
pkill -f "ADV20-REMOTEVM/scripts/rendezvous.py"
sleep 1
rm -rf /srv/qubes-lab/runs/ADV20-REMOTEVM
echo "processes left with adv20 in their command line: $(pgrep -af 'adv20|ADV20-REMOTEVM' | grep -v -e pgrep -e teardown | wc -l)"
echo "lab dirs left: $(ls -d /srv/e2e/adv20* 2> /dev/null | wc -l)"
echo "run dir left: $(ls -d /srv/qubes-lab/runs/ADV20-REMOTEVM 2> /dev/null | wc -l)"
echo "rendezvous ports listening: $(ss -ltn | grep -c -E ':(42022|42023) ')"
echo "other labs still running: $(pgrep -af 'qemu-system.*-name qubes-' | sed -E 's/.*-name (qubes-[^ ]+).*/\1/' | tr '\n' ' ')"
