#!/bin/bash
set -euo pipefail
L=/srv/qubes-lab/runs/completion-20261212/EXP-U70-ver
VM=$L/vm
SSH="ssh -i $VM/lab_key -p 22271 -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null"
bash "$VM/vm-stop.sh"
bash "$VM/vm-start.sh" stock
$SSH <email> 'bash -s' < "$VM/payload-dom0.sh" | tee "$L/logs/payload-proof-stock.log"
bash "$VM/vm-stop.sh"
echo "PAYLOAD_PROOF_DONE"
