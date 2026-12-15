#!/bin/bash
# r44-audit: the dom0-side regression items, one after another, each under a shared lock on admin/.qubesd.lock so the
# firewall batch's qubesd restart (exclusive lock) never lands in the middle of one; a pause between steps lets it in.
K=/root/completion-20261212/r44-audit; LK=$K/admin/.qubesd.lock; P=$K/logs/chain2.progress
mkdir -p $K/logs; ln -sfn $K/254 $K/r254
step() { # $1 name, $2 command
  echo "$(date -u +%T) start $1" >> $P
  flock -s $LK bash -c "$2"; local rc=$?
  echo "$(date -u +%T) end $1 rc=$rc" >> $P
  sleep 45
}
step 254 "bash $K/254/run254-r44.sh > /dev/null 2>&1"
step 262-real "bash $K/262/t262-r44.sh real > /dev/null 2>&1"
step 262-sandbox "bash $K/262/t262-r44.sh sandbox > /dev/null 2>&1"
step 262-cleanup "bash $K/262/t262-r44.sh cleanup > /dev/null 2>&1"
step 545 "bash $K/545/run545-r44.sh > /dev/null 2>&1"
step 66 "bash $K/66/run66-r44.sh > /dev/null 2>&1"
step 1022 "bash $K/1022/run1022-r44.sh > /dev/null 2>&1"
step 715 "cd $K/715 && python3 f01_run-r44.py fedora-44-xfce r44-stock > $K/715/f01-r44-stock.log 2>&1"
echo "$(date -u +%T) CHAIN2_DONE" >> $P
