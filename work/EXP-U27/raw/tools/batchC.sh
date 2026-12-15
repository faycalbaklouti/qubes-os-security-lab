#!/bin/bash
# Phase C: firewall daemon killed / stopped / nft failing (runtime, new client, boot); qubesd restart during start;
# ipv6 feature and provides_network changed at runtime
R=/root/completion-20261212/EXP-U27/runs; X=/root/completion-20261212/EXP-U27/tools/run2.sh
echo "$(date -u +%FT%TZ) PHASE-C START boot_id=$(cat /proc/sys/kernel/random/boot_id)" >> $R/progress.log
$X reset_topo; $X t3_control
$X reset_topo; $X t3_fw sigkill
$X reset_topo; $X t3_fw sigstop
$X reset_topo; $X t3_fw nftfail
$X reset_topo; $X t3_nftfail_newclient
$X reset_topo; $X t3_nftfail_boot
$X reset_topo; $X t5_boot_stale 1
$X reset_topo; $X t5_qubesd_restart 2
$X reset_topo; $X t5_qubesd_restart 6
$X reset_topo; $X t5_ipv6_runtime
$X reset_topo; $X t5_provides_runtime
$X t2_panic2 e2e-u27-fwa e2e-u27-c1 e2e-u27-vc
$X t2_panic2 e2e-u27-vpn e2e-u27-vc
echo "$(date -u +%FT%TZ) PHASE-C DONE" >> $R/progress.log
