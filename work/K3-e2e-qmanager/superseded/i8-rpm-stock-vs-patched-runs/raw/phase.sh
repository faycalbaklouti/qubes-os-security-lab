#!/bin/bash
# phase.sh NAME: the Apply-then-OK scenario on the currently installed qubes-manager
set -u
D=/root/e2e/K3; K=$D/k3.sh; P=$1
echo "===== scenario '$P' with $(rpm -q qubes-manager)" | tee -a $D/run.log
$K reset
$K fw "start: limited, no temporary access"
$K open
$K click 29 558 "tick 'Allow full access for'"
$K click 189 559 "focus the minutes box"
$K key ctrl+a
$K key 1
$K shot $P-1-ticked-1-minute
$K click 780 641 "Apply"
sleep 2
$K fw "after Apply"
$K shot $P-2-after-apply
echo "$(date -u +%T) waiting 75 s with the window open" | tee -a $D/run.log
sleep 73
$K fw "75 s after Apply (the 1 minute has passed)"
$K shot $P-3-window-still-open
$K click 613 641 "OK"
sleep 3
$K state
$K fw "after OK"
$K open
$K shot $P-4-reopened-after-ok
$K click 699 641 "Cancel (reopened window, nothing changed)"
sleep 2
$K state
$K fw "end of scenario '$P'"
