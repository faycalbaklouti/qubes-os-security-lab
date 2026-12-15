#!/usr/bin/env bash
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
cd "$HERE"
A="bash $HERE/arm.sh"
W=e2e-u33f-win
$A verifier5-stock-steps "qvm-kill $W 2>/dev/null; sleep 3; bash swap.sh revert; bash verifier_steps.sh stock"
$A verifier1-stock "qvm-kill $W 2>/dev/null; sleep 3; bash verifier.sh on && bash run_attack.sh stock-verifier-attack yes write,read; bash post_crash.sh stock-verifier-attack"
$A verifier1-ref "bash swap.sh install ref && bash run_attack.sh ref-verifier-attack yes write,read; bash post_crash.sh ref-verifier-attack"
$A verifier-off "bash verifier.sh off; bash swap.sh revert"
echo "$(date -u +%FT%TZ) EXP-U33-F01-FABLE END: stock xenvbd.sys and Driver Verifier off inside e2e-u33f-win; dom0 packages untouched" >> /root/e2e/SWAP.log
echo "MATRIX3_DONE $(date -u +%FT%TZ)" >> logs/matrix.log
