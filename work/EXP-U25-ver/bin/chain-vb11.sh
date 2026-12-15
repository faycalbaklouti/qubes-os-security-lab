#!/bin/bash
set -u
W=/srv/qubes-lab/runs/EXP-U25-ver; B=$W/bin; L=$W/logs
until grep -q CHAIN_VB10_DONE $L/chain-vb10.out; do sleep 10; done
echo "CHAIN vb11 start $(date -u +%FT%TZ)"
$B/d0bg.sh start u25vb vb11 $B/vb-11-opens-clean.sh | tail -1
sleep 420
$B/d0bg.sh wait u25vb vb11 3000
echo "CHAIN_VB11_DONE $(date -u +%FT%TZ)"
