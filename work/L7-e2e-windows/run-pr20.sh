#!/bin/bash
# run-pr20.sh <tag> : qubes.OpenURL scenario against e2e-l7-win, with full-screen screenshots
T=$1; D=/root/e2e/L7/runs/pr20-$T; mkdir -p $D; Q=/root/e2e/L7/qw
exec > >(tee $D/run.log) 2>&1
echo "=== pr20 $T $(date -u +%FT%TZ)"
/root/e2e/L7/wps e2e-l7-win kill < /root/e2e/L7/procs.ps1
printf '%s\n' '"open-url.exe sha256: " + (Get-FileHash "C:\Program Files\Qubes Tools\qubes-rpc-services\open-url.exe").Hash.ToLower()' | /root/e2e/L7/wps e2e-l7-win
echo "--- calls from e2e-l7-mgmt"
$Q qvm-run -q --pass-io e2e-l7-mgmt '~/wt/pr20-mgmt.sh'
sleep 12
echo "--- processes and markers in e2e-l7-win after the calls"
/root/e2e/L7/wps e2e-l7-win < /root/e2e/L7/procs.ps1
flock -w 900 /root/e2e/LOCK.display bash /root/e2e/L7/fullshot.sh $D/screen.png '^\[e2e-l7-win\]'
/root/e2e/L7/wps e2e-l7-win kill < /root/e2e/L7/procs.ps1
