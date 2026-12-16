#!/bin/bash
# Stop a run of this lane and remove its per-run overlays: reset.sh <stock|pr>
cd /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-antievilmaid/e2e
V=$1
for p in $(pgrep -f "bash (run|driver).sh $V|bootdrive.py /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-antievilmaid/e2e/out-$V"); do kill $p; done
sleep 2
podman rm -f rv3-aemvm >/dev/null 2>&1
rm -rf sys-$V.qcow2 luks-$V.qcow2 stick1-$V.img stick2-$V.img tpm-$V out-$V run-$V.log
echo RESET-$V
