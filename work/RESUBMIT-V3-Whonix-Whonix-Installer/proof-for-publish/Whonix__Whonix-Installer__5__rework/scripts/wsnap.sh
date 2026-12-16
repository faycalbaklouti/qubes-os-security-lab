#!/bin/bash
# wsnap.sh save|load <name>: internal qcow2 snapshot of the running Windows VM (HMP savevm/loadvm)
W=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-Whonix-Whonix-Installer/e2e; cd $W
python3 -W ignore qmp.py vm/qmp.sock human-monitor-command "{\"command-line\": \"${1}vm $2\"}"
python3 -W ignore qmp.py vm/qmp.sock human-monitor-command '{"command-line": "info snapshots"}'
