#!/bin/bash
# Runs in the firewall qube: print the client's nftables chain (the rules really enforced)
# whenever it changes. usage: nftwatch.sh CHAIN
CHAIN=$1; last=
while :; do
  cur=$(nft list chain ip qubes-firewall "$CHAIN" 2>&1 | grep -vE '^[[:space:]]*(table|chain|\})' | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' | paste -sd'|')
  if [ "$cur" != "$last" ]; then echo "$cur"; last=$cur; fi
  sleep 0.3
done
