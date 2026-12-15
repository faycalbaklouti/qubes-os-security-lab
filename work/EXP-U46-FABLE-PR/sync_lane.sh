#!/bin/bash
# Copy this lane's deliverables and records to its directory on the lab host.
# STATUS is not copied: it is written there last, by hand.
set -e
cd "$(dirname "$0")"
L=/srv/qubes-lab/runs/completion-20261212/EXP-U46-FABLE-PR
rsync -a --delete \
    --exclude /repo --exclude /repo-proto --exclude /stage3 --exclude /evidence \
    --exclude /tmp --exclude /.rsh --exclude /ver-setup --exclude /STATUS \
    -e "ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none" \
    ./ aws:$L/
ssh -n -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws \
    "cd $L && ls && du -sh . | cut -f1"
