#!/bin/bash
# vnc.sh <tag> <vncdo args...>  -- runs vncdotool against the VM VNC unix socket through a socat TCP bridge
TAG=$1; shift
PORT=$((5930 + $(echo -n $TAG | cksum | cut -c1-2) % 50))
socat TCP-LISTEN:$PORT,bind=127.0.0.1,reuseaddr,fork UNIX-CONNECT:/srv/e2e/runs/i3/vm/$TAG/vnc.sock & SP=$!
sleep 0.5
timeout 60 /srv/e2e/runs/i3/venv/bin/vncdo -s 127.0.0.1::$PORT "$@"; rc=$?
kill $SP 2>/dev/null; wait $SP 2>/dev/null
exit $rc
