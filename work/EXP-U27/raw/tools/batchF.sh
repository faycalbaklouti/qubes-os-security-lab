#!/bin/bash
R=/root/completion-20261212/EXP-U27/runs; X=/root/completion-20261212/EXP-U27/tools/run2.sh
echo "$(date -u +%FT%TZ) PHASE-F START boot_id=$(cat /proc/sys/kernel/random/boot_id)" >> $R/progress.log
$X t3_boot_case stock-2 fail
$X t3_boot_case stock-3 fail
$X t3_boot_case stock-once once
$X t3_fwrestart stock
$X fix_install
$X t3_boot_case patched-1 fail
$X t3_boot_case patched-once once
$X t3_boot_case patched-ok ok
$X t3_fwrestart patched
$X t2_fix_vpn
$X t5_fwdisabled
$X fix_revert
$X t3_boot_case reverted-1 fail
echo "$(date -u +%FT%TZ) PHASE-F DONE" >> $R/progress.log
