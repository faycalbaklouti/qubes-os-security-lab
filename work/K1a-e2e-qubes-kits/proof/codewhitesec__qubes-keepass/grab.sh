#!/bin/bash
# Runs as "user": captures dom0's whole root window about twice a second
# until $1/STOP exists. Frames: $1/f00001.png ...
D=$1; mkdir -p "$D"; n=0
while [ ! -e "$D/STOP" ]; do
  n=$((n+1)); timeout 5 gm import -window root "$D/$(printf 'f%05d' $n).png" 2>/dev/null
  date -u +%T.%N | cut -c1-12 > /dev/null
  sleep 0.3
done
