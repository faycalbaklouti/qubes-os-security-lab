#!/bin/bash
# dmcmd.sh <stub domain name> <probe command...>: run one probe command in that stub domain (in dom0)
S=$(xl domid "$1") || exit 1
shift
B=/local/domain/$S/data
xenstore-exists $B || xenstore-write $B ""
xenstore-chmod $B n$S
xenstore-rm $B/probeout 2>/dev/null
xenstore-write $B/probecmd "$*"
xenstore-chmod $B/probecmd n$S
for i in $(seq 1 ${DMWAIT:-20}); do
  o=$(xenstore-read $B/probeout 2>/dev/null) && { echo "stub domain d$S: $o"; exit 0; }
  sleep 1
done
echo "NO_ANSWER from d$S"
exit 1
