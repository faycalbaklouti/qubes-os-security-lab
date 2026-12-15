#!/bin/bash
# Phase A: firewall qube and VPN qube killed / shut down / paused / panicked while clients send
R=/root/completion-20261212/EXP-U27/runs; X=/root/completion-20261212/EXP-U27/tools/run2.sh
echo "$(date -u +%FT%TZ) PHASE-A START boot_id=$(cat /proc/sys/kernel/random/boot_id)" >> $R/progress.log
$X t2b kill e2e-u27-fwa e2e-u27-c1 e2e-u27-vc
$X t2b shutdown e2e-u27-fwa e2e-u27-c1 e2e-u27-vc
$X t2b pause e2e-u27-fwa e2e-u27-c1 e2e-u27-vc
$X t2b pausetighten e2e-u27-fwa e2e-u27-c1
$X t2b panic e2e-u27-fwa e2e-u27-c1 e2e-u27-vc
$X t2b kill e2e-u27-vpn e2e-u27-vc
$X t2b shutdown e2e-u27-vpn e2e-u27-vc
$X t2b pause e2e-u27-vpn e2e-u27-vc
$X t2b panic e2e-u27-vpn e2e-u27-vc
$X t1_switch_vpn
echo "$(date -u +%FT%TZ) PHASE-A DONE" >> $R/progress.log
