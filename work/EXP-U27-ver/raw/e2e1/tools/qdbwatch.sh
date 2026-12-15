#!/bin/bash
# Log every change of a client's firewall entries in the firewall qube's QubesDB (read in dom0).
# usage: qdbwatch.sh FIREWALL_QUBE CLIENT_IP LOGFILE
FW=$1; IP=$2; OUT=$3; last=
while :; do
  cur=$(qubesdb-multiread -d "$FW" "/qubes-firewall/$IP/" 2>&1 | tr '\n' ';')
  if [ "$cur" != "$last" ]; then echo "$(date +%s.%3N) $cur" >> "$OUT"; last=$cur; fi
  sleep 0.2
done
