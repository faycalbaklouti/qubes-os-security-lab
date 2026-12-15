#!/bin/bash
# usage: rx.sh <local script> [args]  -> runs it as root in the lab dom0
W=/srv/qubes-lab/runs/completion-20261212/EXP-U4-lv-e2e
scp -q "$1" /tmp/opencode/u4lv/inlab2.sh aws4:$W/
ssh -o BatchMode=yes aws4 "bash $W/inlab2.sh $*"
