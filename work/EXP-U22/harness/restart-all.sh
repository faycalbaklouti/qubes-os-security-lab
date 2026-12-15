#!/bin/bash
# stop every worker, rebuild all targets, restart with the unchanged campaign deadline
W=/srv/qubes-lab/runs/completion-20261212/EXP-U22
export DEADLINE=$(cat $W/out/logs/deadline)
echo "$(date -u +%FT%TZ) restart-all: stopping workers" >> $W/out/logs/campaign.txt
podman stop -t 3 $(podman ps --format '{{.Names}}' | grep '^u22-w') > /dev/null 2>&1
bash $W/harness/prep-build.sh 2>&1 | grep -c "guid_fuzz$"
bash $W/harness/prep-build-agent.sh 2>&1 | grep -v "^patching file\|^u22:\|^INFO" | tail -24
. $W/harness/campaign.sh out 0 600
run run-guid-worker.sh 0 main default
run run-guid-worker.sh 1 main default utf8fs traybg trayborder traytint2 noovr
run run-guid-worker.sh 2 main verbose ebuf hvm guivm deny default
run run-guid-worker.sh 3 r43 default
run run-guid-worker.sh 4 r43 utf8fs traybg trayborder traytint2 verbose ebuf hvm guivm deny noovr
run run-agent-worker.sh 6 amainfix default verbose uinput wipe nomod big
run run-agent-worker.sh 7 ar43fix default verbose uinput wipe nomod
sleep 4; podman ps --format '{{.Names}} {{.Status}}' | grep u22-w
