#!/bin/sh
while :; do
  for h in aws4 aws3; do
    out=$(timeout 40 ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none $h 'sh /srv/e2e/scripts/lab-capacity.sh 16' 2>&1)
    echo "$(date -u +%FT%TZ) $h $out" >> /srv/lanes/RESUBMIT-CODE-mgmt-salt/capacity.log
    case "$out" in "CAPACITY OK"*) echo "LAB-CAPACITY-OK $h $out"; exit 0;; esac
  done
  sleep 600
done
