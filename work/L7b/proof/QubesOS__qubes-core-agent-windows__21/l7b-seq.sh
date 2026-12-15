#!/bin/bash
# seq.sh <variant> [files]: swap QWT files in e2e-l7-win (stock restores all), reboot the qube, show swap.log
L=/root/e2e/L7
echo "=== $(date -u +%FT%TZ) swap e2e-l7-win to $1 $2"
$L/wps e2e-l7-win $1 "$2" < $L/doswap.ps1
sleep 45
bash $L/restartwin.sh e2e-l7-win
$L/wps e2e-l7-win < $L/l7b-swaplog.ps1
