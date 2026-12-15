#!/bin/bash
# Log every change of what dom0 shows for a qube's firewall (qvm-firewall --raw QUBE list).
# usage: fwlistwatch.sh QUBE LOGFILE
VM=$1; OUT=$2; last=
while :; do
  cur=$(qvm-firewall --raw "$VM" list 2>&1 | tr '\n' ';')
  if [ "$cur" != "$last" ]; then echo "$(date +%s.%3N) $cur" >> "$OUT"; last=$cur; fi
  sleep 5
done
