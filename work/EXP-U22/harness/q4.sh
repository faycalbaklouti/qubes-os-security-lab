#!/bin/bash
W=/srv/qubes-lab/runs/completion-20261212/EXP-U22
cd $W
echo "boot_id=$(cat /proc/sys/kernel/random/boot_id) host=$(hostname) $(date -u +%FT%TZ)"
ls -la build/*/guid_fuzz build/*/agent_fuzz | awk '{print $5, $6, $7, $8, $9}'
sha256sum harness/guid_drv.c harness/agent_drv.c harness/u22_rt.c harness/guid_glue.c harness/agent_glue.c harness/guid_mut.c | cut -c1-16,65-
podman image inspect localhost/u22-fuzz:f41c --format '{{.Id}} {{.Created}}' 
cat image/Containerfile; echo ---; cat image/Containerfile.2; echo ---; cat image/Containerfile.3; echo ---; cat image/qubes-dom0.repo
nohup bash $W/harness/run-triage.sh > /dev/null 2>&1 &
echo "triage started pid $!"
