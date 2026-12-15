#!/bin/bash
P=$(pgrep -f 'btrfs-auto[.]sh|r255-watch[.]py /srv/e2e/r255b' | tr '\n' ' '); echo "stopping: $P"; [ -n "$P" ] && kill $P; sleep 1
Q=$(cat /srv/e2e/r255b/vm/qemu.pid 2>/dev/null); [ -n "$Q" ] && kill "$Q" && echo "stopped r255b QEMU $Q"; sleep 3
