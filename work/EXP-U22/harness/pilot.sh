#!/bin/bash
. /srv/qubes-lab/runs/completion-20261212/EXP-U22/harness/campaign.sh out-pilot 180 180
run 0 main default
run 1 main utf8fs
run 2 main verbose
run 3 r43 default
run 4 r43 traybg
run 5 main hvm
sleep 2; podman ps --format '{{.Names}} {{.Status}}' | grep u22
