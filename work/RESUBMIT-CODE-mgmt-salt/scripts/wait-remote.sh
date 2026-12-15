#!/bin/bash
KIND=$1; NAME=$2
F=/root/e2e/RESUBMIT-CODE-mgmt-salt/logs/$KIND-$NAME.out
SSH="ssh -n -o BatchMode=yes -o ConnectTimeout=20 perf2bm"
SEEN=0
show() {
  N=$($SSH "wc -l < $F" 2>/dev/null || echo $SEEN)
  if [ "$N" -gt "$SEEN" ]; then
    $SSH "sed -n '$((SEEN + 1)),${N}p' $F" 2>/dev/null | grep -E 'start |done |PHASE_DONE|CHAIN_|WINDOW_DONE|SWAP_FAILED|WRONG_HOST|holding|waiting' | cut -c1-300
    SEEN=$N
  fi
}
while true; do
  show
  if $SSH "grep -q -E 'CHAIN_DONE|CHAIN_STOP|WRONG_HOST' $F" 2>/dev/null; then
    show
    break
  fi
  sleep 20
done
echo "REMOTE-WATCH-END $KIND $NAME"
