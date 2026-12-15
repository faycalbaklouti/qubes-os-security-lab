#!/bin/bash
# EXP-U27-ver: copy the dom0-side logs of a run (everything written by dom0) to the L0 host
NAME=$1; W=/srv/qubes-lab/runs/EXP-U27-ver; P=$W/out/$NAME.dom0side; mkdir -p $P
timeout 280 /srv/e2e/u27v/d0 "tar -C /root/completion-20261212/EXP-U27-ver/runs/$NAME -cf - ." < /dev/null | tar -C $P -xf -
echo "fetch rc=$? files=$(ls $P | wc -l)"
cd $W && python3 analyze-f1.py out/$NAME.dom0side
