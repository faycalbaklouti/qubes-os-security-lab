#!/bin/bash
# Wait for the main lab dom0 to answer through the mux, then run dom0-checks.sh once.
D=/srv/qubes-lab/runs/completion-20261212/LABMUX/postboot
CFG=/srv/qubes-lab/vm/mux/ssh_config
for ((n=0; n<1440; n++)); do
    if MUX_WAIT=10 timeout 600 ssh -F $CFG -o ConnectTimeout=500 dom0 true 2>/dev/null; then
        MUX_WAIT=10 timeout 1800 ssh -F $CFG dom0 "bash -s" < $D/dom0-checks.sh > $D/result.log 2>&1
        grep -q CHECKS_DONE $D/result.log && { echo "$(date -u +%FT%TZ) done" >> $D/run.log; exit 0; }
        echo "$(date -u +%FT%TZ) checks incomplete, retrying" >> $D/run.log
    fi
    sleep 60
done
echo "$(date -u +%FT%TZ) gave up after 24h" >> $D/run.log
