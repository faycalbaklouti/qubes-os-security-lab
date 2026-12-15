#!/bin/sh
S="ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none -o ConnectTimeout=20"
while :; do
  for h in aws3 aws4; do
    o=$($S $h sh /srv/e2e/scripts/lab-capacity.sh 16 2>&1 | tail -1)
    echo "$(date -u +%FT%TZ) $h $o" >> /srv/lanes/EXP-U36/lab/capacity.log
    case "$o" in "CAPACITY OK"*) echo "READY $h $o"; exit 0;; esac
  done
  sleep 600
done
