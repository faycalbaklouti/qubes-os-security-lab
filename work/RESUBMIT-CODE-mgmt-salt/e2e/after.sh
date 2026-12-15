#!/bin/bash
L=/root/e2e/RESUBMIT-CODE-mgmt-salt
FIRST=$1; NEXT=$2
until grep -q -E "CHAIN_DONE $FIRST|CHAIN_STOP|WRONG_HOST|SWAP_FAILED" $L/logs/chain-$FIRST.out; do sleep 5; done
if grep -q "CHAIN_DONE $FIRST" $L/logs/chain-$FIRST.out; then
  exec bash $L/chain.sh $NEXT
fi
echo "$(date -u +%FT%TZ) CHAIN_STOP $NEXT: chain $FIRST did not finish"
