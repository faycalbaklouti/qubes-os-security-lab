#!/bin/bash
# stock packages, own qubes only, no dom0-global change: before runs of findings 03 and 05
. /root/e2e/exp-u2-ver/e2e/lib.sh
mkdir -p $D/logs
{ hdr; mkqubes; f03; } > $D/logs/f03-before-stock.log 2>&1
{ hdr; f05; } > $D/logs/f05-before-stock.log 2>&1
echo phaseA done
