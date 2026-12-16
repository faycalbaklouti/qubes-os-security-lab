#!/bin/bash
# wdo.sh <v> <name> <qmp args...>: one input action on the VM desktop, then a screenshot shots/<v>-<name>.png
V=$1; N=$2; shift 2
W=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-Whonix-Whonix-Installer/e2e; cd $W
export QMP_EVENTLOG=$W/shots/events-$V.jsonl
[ "$1" != "none" ] && python3 qmp.py vm/qmp.sock "$@"
sleep ${WAIT:-3}
python3 qmp.py vm/qmp.sock shot shots/$V-$N.png
