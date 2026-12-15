#!/bin/bash
# EXP-U27 attempt 2, batch 2: firewall daemon killed/stopped/nft failing (runtime and boot), qubesd restart during start,
# ipv6 feature and provides_network changed at runtime
R=/root/completion-20261212/EXP-U27/runs; X=/root/completion-20261212/EXP-U27/tools/run2.sh
echo "$(date -u +%FT%TZ) BATCH2 START boot_id=$(cat /proc/sys/kernel/random/boot_id)" >> $R/progress.log
$X t3_control
$X t3_fw sigkill
$X t3_fw sigstop
$X t3_fw nftfail
$X t3_nftfail_newclient
$X t3_nftfail_boot
$X t5_boot_stale 1
$X t5_qubesd_restart 2
$X t5_qubesd_restart 6
$X t5_ipv6_runtime
$X t5_provides_runtime
echo "$(date -u +%FT%TZ) BATCH2 DONE" >> $R/progress.log
