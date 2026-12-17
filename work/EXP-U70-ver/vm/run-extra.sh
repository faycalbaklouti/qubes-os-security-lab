#!/bin/bash
set -euo pipefail
L=/srv/qubes-lab/runs/completion-20261212/EXP-U70-ver
VM=$L/vm
SSH="ssh -i $VM/lab_key -p 22271 -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null"
bash "$VM/mkvm.sh"
bash "$VM/vm-stop.sh"
bash "$VM/vm-start.sh" stock
$SSH <email> 'bash -s' < "$VM/extra-dom0.sh" | tee "$L/logs/targeted-stock.log"
bash "$VM/vm-stop.sh"
echo "TARGETED_DONE"
