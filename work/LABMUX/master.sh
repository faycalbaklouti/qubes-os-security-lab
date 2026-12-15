#!/bin/bash
# Keep one SSH master to the lab dom0 over the virtio-serial port.
# Runs in the foreground (systemd user unit dom0-mux.service restarts it).
set -u
D=/srv/qubes-lab/vm/mux
CFG=$D/ssh_config
exec 9>$D/master.lock
flock -n 9 || { echo "another master.sh holds $D/master.lock"; exit 0; }
while :; do
    if [ -S $D/dom0.cm ] && ssh -F $CFG -o ControlMaster=no -o ProxyCommand=/bin/false -S $D/dom0.cm -O check dom0-master 2>/dev/null; then
        # master alive: probe it end to end every 60s
        sleep 60
        continue
    fi
    rm -f $D/dom0.cm
    echo "$(date -u +%FT%TZ) starting master" >&2
    # -N -M in the foreground (ControlPersist would fork; keep it as our child)
    ssh -F $CFG -o ControlPersist=no -M -N dom0-master &
    pid=$!
    wait $pid
    echo "$(date -u +%FT%TZ) master exited rc=$?" >&2
    sleep 5
done
