#!/bin/bash
# usage: run.sh <label> <mode>
set -e
W=/srv/qubes-lab/runs/completion-20261212/EXP-U4-lv-e2e
scp -q /tmp/opencode/u4lv/live-detach.sh /tmp/opencode/u4lv/inlab.sh aws4:$W/
ssh -o BatchMode=yes aws4 "bash $W/inlab.sh $1 $2"
