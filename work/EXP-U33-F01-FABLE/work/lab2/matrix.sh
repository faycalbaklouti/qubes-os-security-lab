#!/usr/bin/env bash
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
cd "$HERE"
A="bash $HERE/arm.sh"
echo "$(date -u +%FT%TZ) EXP-U33-F01-FABLE START: xenvbd.sys test builds swapped inside throwaway qube e2e-u33f-win (no dom0 package swap), block device from e2e-u33f-blk" >> /root/e2e/SWAP.log
$A control "bash run_attack.sh control no write,read"
$A stock-attack "bash run_attack.sh stock-attack yes write,read"
$A base "bash swap.sh install base && bash run_attack.sh base-attack yes write,read"
$A ref "bash swap.sh install ref && bash run_attack.sh ref-attack yes write,read && bash reg_disks.sh ref"
$A reverted "bash swap.sh revert && bash run_attack.sh reverted-attack yes write,read"
$A ab "bash swap.sh install ab && bash run_attack.sh ab-attack yes write,read"
$A b "bash swap.sh install b && bash run_attack.sh b-attack yes write,read"
$A restore "bash swap.sh revert"
echo "$(date -u +%FT%TZ) EXP-U33-F01-FABLE END: stock xenvbd.sys restored inside e2e-u33f-win; dom0 packages untouched" >> /root/e2e/SWAP.log
echo "MATRIX_DONE $(date -u +%FT%TZ)" >> logs/matrix.log
