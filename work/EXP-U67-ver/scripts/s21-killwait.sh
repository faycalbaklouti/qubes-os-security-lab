#!/bin/bash
for p in $(pgrep -f "D-SEEN-DONE"); do [ "$p" != "$$" ] && ps -o pid,args -p $p | tail -1 | cut -c1-120 && kill $p; done
sleep 1
pgrep -fa "D-SEEN-DONE" | cut -c1-80 || true
