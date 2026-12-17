#!/bin/bash
set -euo pipefail
L=/srv/qubes-lab/runs/completion-20261212/EXP-U70-ver
VM=$L/vm
SSH="ssh -i $VM/lab_key -p 22271 -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null"

run_one() {
	local arm=$1
	local tag=$2
	local extra=$3
	echo ">>> STARTING $arm (kernel=$tag, extra=$extra)"
	bash "$VM/vm-stop.sh"
	bash "$VM/vm-start.sh" "$tag"
	$SSH <email> 'bash -s' "$arm" "$tag" "$extra" < "$VM/dom0-arm.sh" | tee "$L/logs/${arm}.log"
	bash "$VM/vm-stop.sh"
	echo ">>> FINISHED $arm"
}

run_one arm1-stock stock 1
run_one arm2-fixed fixed 0
run_one arm3-reverted stock 0
echo "ALL_ARMS_DONE"
