#!/bin/bash
set -u
W=/srv/qubes-lab/runs/EXP-U25-ver; B=$W/bin; L=$W/logs
until grep -q CHAIN_VB8_DONE $L/chain-vb8.out; do sleep 10; done
echo "CHAIN vb9 start $(date -u +%FT%TZ)"
$B/d0bg.sh start u25vb vb09 $B/vb-09-settle-and-opens.sh | tail -1
$B/d0bg.sh wait u25vb vb09 3300
echo "CHAIN_VB9_DONE $(date -u +%FT%TZ)"
