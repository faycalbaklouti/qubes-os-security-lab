#!/bin/sh
while :; do
  for h in aws4 aws3; do
    timeout 60 scp -q -o BatchMode=yes -o ControlMaster=no -o ControlPath=none /srv/lanes/RESUBMIT-CODE-mgmt-salt/scripts/lab-boot.sh $h:/tmp/rcms-lab-boot.sh || continue
    out=$(timeout 1500 ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none $h 'bash /tmp/rcms-lab-boot.sh' 2>&1)
    echo "$(date -u +%FT%TZ) $h: $out" >> /srv/lanes/RESUBMIT-CODE-mgmt-salt/capacity.log
    case "$out" in *LAB_READY*) echo "$h" > /srv/lanes/RESUBMIT-CODE-mgmt-salt/LABHOST; echo "LAB-BOOTED $h"; exit 0;; esac
    case "$out" in *NOT_BOOTING*) ;; *) echo "LAB-BOOT-PROBLEM $h"; exit 1;; esac
  done
  sleep 600
done
