#!/bin/bash
# Phase B: Whonix gateway killed / shut down / paused while the workstation sends
R=/root/completion-20261212/EXP-U27/runs; X=/root/completion-20261212/EXP-U27/tools/run2.sh
echo "$(date -u +%FT%TZ) PHASE-B START boot_id=$(cat /proc/sys/kernel/random/boot_id)" >> $R/progress.log
$X ws_prep
$X t2b kill sys-whonix e2e-u27-ws
$X t2b shutdown sys-whonix e2e-u27-ws
$X t2b pause sys-whonix e2e-u27-ws
echo "$(date -u +%FT%TZ) PHASE-B DONE" >> $R/progress.log
