#!/usr/bin/env bash
D=/root/e2e/EXP-U33-F01-FABLE/v2
cd $D
export WIN_QUBE=e2e-u33f-win STORAGE_QUBE=e2e-u33f-blk
{
echo "CMP_START $(date -u +%FT%TZ)"
flock -w 2400 /root/e2e/LOCK bash -c '
  qvm-kill e2e-u33f-win 2>/dev/null; sleep 3
  bash swap.sh revert || echo SWAP_REVERT_FAILED
  bash verifier_steps.sh stock
'
echo "CMP_END rc=$? $(date -u +%FT%TZ)"
} >> logs/matrix.log 2>&1
