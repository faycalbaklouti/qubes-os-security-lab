#!/bin/bash
# run-pr20.sh <tag> : qubes.OpenURL scenario against e2e-l7-win, with a full-screen screenshot
T=$1; D=/root/e2e/L7/runs/pr20-$T; mkdir -p $D; Q=/root/e2e/L7/qw; L=/root/e2e/L7
exec > >(tee $D/run.log) 2>&1
echo "=== pr20 $T $(date -u +%FT%TZ)"
$L/wps e2e-l7-win kill < $L/procs.ps1
printf '%s\n' '"open-url.exe sha256: " + (Get-FileHash "C:\Program Files\Qubes Tools\qubes-rpc-services\open-url.exe").Hash.ToLower()' | $L/wps e2e-l7-win
echo "--- calls from e2e-l7-mgmt"
$Q qvm-run -q --pass-io e2e-l7-mgmt '~/wt/pr20-mgmt.sh'
sleep 12
echo "--- processes and markers in e2e-l7-win after the calls"
$L/wps e2e-l7-win < $L/procs.ps1
flock -w 900 /root/e2e/LOCK.display bash $L/shotwin.sh $D/screen.png
$L/wps e2e-l7-win kill < $L/procs.ps1
