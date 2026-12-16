#!/bin/bash
# guistart.sh [qube]: start qubes-guid for the Windows test qube; qvm-start-gui skips it on this host, as it did for the EXP-U33 lane
VM=${1:-e2e-rcaw-win}
. /root/e2e/RESUBMIT-CODE-core-agent-windows/session.sh
if ! pgrep -f "[q]ubes-guid -N $VM " >/dev/null; then
  xid=$(xl domid "$VM")
  X "nohup /usr/bin/qubes-guid -N $VM -c 0xcc0000 -l 1 -q -d $xid > /tmp/rcaw-guid-$VM.log 2>&1 &"
  sleep 5
fi
pgrep -af "[q]ubes-guid -N $VM " | cut -c1-120 || tail -5 /tmp/rcaw-guid-$VM.log
