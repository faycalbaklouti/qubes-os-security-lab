#!/usr/bin/env bash
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
cd "$HERE"
A="bash $HERE/arm.sh"
echo "$(date -u +%FT%TZ) EXP-U33-F01-FABLE START: more runs in throwaway qube e2e-u33f-win (xenvbd.sys test build, Driver Verifier inside the qube; no dom0 package swap)" >> /root/e2e/SWAP.log
$A resize-stock "bash reg_resize.sh stock"
$A resize-ref "bash swap.sh install ref && bash reg_resize.sh ref"
$A verifier-ref "bash verifier.sh on && bash run_attack.sh ref-verifier-attack yes write,read && bash post_crash.sh ref-verifier-attack"
$A verifier-stock "bash swap.sh revert && bash run_attack.sh stock-verifier-attack yes write,read; bash post_crash.sh stock-verifier-attack"
$A verifier-off "bash verifier.sh off"
echo "$(date -u +%FT%TZ) EXP-U33-F01-FABLE END: stock xenvbd.sys and Driver Verifier off inside e2e-u33f-win; dom0 packages untouched" >> /root/e2e/SWAP.log
echo "MATRIX2_DONE $(date -u +%FT%TZ)" >> logs/matrix.log
