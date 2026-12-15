#!/bin/bash
# main campaign: 14400 s budget minus 255 s of pilots
. /srv/qubes-lab/runs/completion-20261212/EXP-U22/harness/campaign.sh out 14100 600
echo $DEADLINE > /srv/qubes-lab/runs/completion-20261212/EXP-U22/out/logs/deadline
run run-guid-worker.sh 0 main default
run run-guid-worker.sh 1 main default utf8fs traybg trayborder traytint2 noovr
run run-guid-worker.sh 2 main verbose ebuf hvm guivm deny default
run run-guid-worker.sh 3 r43 default
run run-guid-worker.sh 4 r43 utf8fs traybg trayborder traytint2 verbose ebuf hvm guivm deny noovr
run run-guid-worker.sh 5 main default
sleep 3; podman ps --format '{{.Names}} {{.Status}}' | grep u22-w
