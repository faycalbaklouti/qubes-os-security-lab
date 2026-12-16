#!/bin/bash
# wq.sh <cmd>: run one cmd.exe command line in the Windows VM over SSH
E=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-Whonix-Whonix-Installer/e2e
ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -i $E/vm/win-build.key -p 22491 user@127.0.0.1 "$1"
