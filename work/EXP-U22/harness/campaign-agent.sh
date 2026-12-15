#!/bin/bash
# agent workers join the running campaign (same deadline); one duplicate guid worker made room
export DEADLINE=$(cat /srv/qubes-lab/runs/completion-20261212/EXP-U22/out/logs/deadline)
podman stop -t 3 u22-w6 u22-w7 > /dev/null 2>&1
sleep 1
. /srv/qubes-lab/runs/completion-20261212/EXP-U22/harness/campaign.sh out 0 600
run run-agent-worker.sh 6 amainfix default verbose uinput wipe nomod big
run run-agent-worker.sh 7 ar43fix default verbose uinput wipe nomod
sleep 20; podman ps --format '{{.Names}} {{.Status}}' | grep u22-w
tail -3 /srv/qubes-lab/runs/completion-20261212/EXP-U22/out/logs/fuzz-amainfix-6.log | cut -c1-160; tail -3 /srv/qubes-lab/runs/completion-20261212/EXP-U22/out/logs/fuzz-ar43fix-7.log | cut -c1-160
cat /srv/qubes-lab/runs/completion-20261212/EXP-U22/out/logs/worker-6.events /srv/qubes-lab/runs/completion-20261212/EXP-U22/out/logs/worker-7.events | tail -6
