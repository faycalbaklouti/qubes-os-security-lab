#!/bin/bash
source /root/e2e/L2/lib.sh
mkdir -p $B/shots/probe /var/tmp/l2e/logs; seq 1 40 | sed 's/^/l2e log line /' > /var/tmp/l2e/logs/l2e-test.log; chmod -R a+rX /var/tmp/l2e
asuser qubes-log-viewer /var/tmp/l2e/logs/l2e-test.log > $B/logs/probe484.log 2>&1 &
P=$!; sleep 8
W=$(asuser timeout 5 xdotool search --onlyvisible --pid $P | tail -1); echo "window $W $(asuser timeout 5 xdotool getwindowname $W)"; asuser timeout 5 xdotool getwindowgeometry $W
bash $B/shot.sh $B/shots/probe/484-logviewer.png "$(asuser timeout 5 xdotool getwindowname $W)"
kill $P; pkill -u user -f qubes-log-viewer
