#!/bin/bash
# Runs as "user": captures dom0's whole root window about twice a second
# until $1/STOP exists. Frames: $1/f00001.png ... The capture omits the mouse
# cursor, so the pointer position at each frame goes to $1/pointer.log
# ("<frame> <epoch> <x> <y>") and is drawn in afterwards.
D=$1; mkdir -p "$D"; n=0
while [ ! -e "$D/STOP" ]; do
  n=$((n+1)); f=$(printf 'f%05d' $n)
  timeout 5 gm import -window root "$D/$f.png" 2>/dev/null
  eval "$(timeout 2 xdotool getmouselocation --shell 2>/dev/null)"
  echo "$f $(date +%s.%N) ${X:--} ${Y:--}" >> "$D/pointer.log"
  sleep 0.3
done
