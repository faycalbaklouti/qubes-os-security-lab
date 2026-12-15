#!/bin/bash
# EXP-U27 attempt 2, batch 1: netvm switches (HVM PV + emulated NIC), stale-rule raw-frame race, net qube kill/shutdown/pause/panic
R=/root/completion-20261212/EXP-U27/runs; X=/root/completion-20261212/EXP-U27/tools/run2.sh
echo "$(date -u +%FT%TZ) BATCH1 START boot_id=$(cat /proc/sys/kernel/random/boot_id)" >> $R/progress.log
$X t0_all a
$X t1_switch e2e-u27-c2
$X t1_switch e2e-u27-c3
for n in 1 2 3; do $X t1_stale_blast e2e-u27-c1 $n; done
$X t2_cycle kill e2e-u27-fwa e2e-u27-c1 e2e-u27-c2 e2e-u27-c3 e2e-u27-vc
$X t2_cycle shutdown e2e-u27-fwa e2e-u27-c1 e2e-u27-vc
$X t2_cycle pause e2e-u27-fwa e2e-u27-c1 e2e-u27-vc
$X t2_cycle pausetighten e2e-u27-fwa e2e-u27-c1
$X t2_cycle panic e2e-u27-fwa e2e-u27-c1 e2e-u27-vc
$X t2_cycle kill e2e-u27-vpn e2e-u27-vc
$X t2_cycle shutdown e2e-u27-vpn e2e-u27-vc
$X t2_cycle pause e2e-u27-vpn e2e-u27-vc
$X t2_cycle panic e2e-u27-vpn e2e-u27-vc
$X t2_cycle kill sys-whonix e2e-u27-ws
$X t2_cycle shutdown sys-whonix e2e-u27-ws
$X t2_cycle pause sys-whonix e2e-u27-ws
echo "$(date -u +%FT%TZ) BATCH1 DONE" >> $R/progress.log
