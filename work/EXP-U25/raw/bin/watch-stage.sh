#!/bin/bash
# watch-stage.sh <lab> <rcfile> <outfile>: print stage markers as they change, exit when the rc file exists
cd /srv/qubes-lab/runs/EXP-U25
lab=$1; rcf=$2; outf=$3; last=""
for i in $(seq 1 110); do
  o=$(printf 'cat %s 2>/dev/null; echo; tr "\\r" "\\n" < %s | grep -a -E "^-+> " | tail -1\n' "$rcf" "$outf" | timeout 60 ./bin/d0.py "$lab" 50 - 2>/dev/null)
  rc=$(echo "$o" | grep -E '^[0-9]+$' | head -1)
  st=$(echo "$o" | grep -E '^-+> ' | tail -1)
  [ -n "$st" ] && [ "$st" != "$last" ] && echo "WS $st"
  last=$st
  [ -n "$rc" ] && { echo "WS DONE rc=$rc"; exit 0; }
  sleep 30
done
echo "WS TIMEOUT"
