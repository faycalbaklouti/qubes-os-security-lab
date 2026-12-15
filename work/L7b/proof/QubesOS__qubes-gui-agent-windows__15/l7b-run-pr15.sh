#!/bin/bash
# run-pr15.sh <tag>: QubesOS/qubes-gui-agent-windows#15 scenario. A user in the Windows qube lowers the desktop
# resolution from inside Windows (1024x768 -> 800x600, the same call Display settings makes), then sets it back.
# Records gui-agent log, the dom0 GUI daemon log and full-screen captures of dom0 :0.
T=$1; D=/root/e2e/L7/runs/pr15-$T; mkdir -p $D; L=/root/e2e/L7; Q=$L/qw
exec > >(tee $D/run.log) 2>&1
echo "=== pr15 $T $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
bash $L/guistart.sh e2e-l7-win
printf '%s\n' '"gui-agent.exe sha256: " + (Get-FileHash "C:\Program Files\Qubes Tools\bin\gui-agent.exe").Hash.ToLower()' | $L/wps e2e-l7-win
glog=/var/log/qubes/guid.e2e-l7-win.log; n0=$(wc -l < $glog)
$Q qvm-run -q e2e-l7-win "notepad" &
sleep 12
flock -w 900 /root/e2e/LOCK.display bash $L/fullshot.sh $D/screen-1-start.png 'Notepad'
echo "--- in e2e-l7-win: set 800x600"
$L/wps e2e-l7-win 800 600 < $L/wintests/l7b-res.ps1
sleep 20
flock -w 900 /root/e2e/LOCK.display bash $L/fullshot.sh $D/screen-2-800x600.png 'Notepad'
echo "--- gui-agent log after the change"
$L/wps e2e-l7-win 40 < $L/wintests/l7b-guilog.ps1
echo "--- in e2e-l7-win: set 1024x768 again"
$L/wps e2e-l7-win 1024 768 < $L/wintests/l7b-res.ps1
sleep 20
flock -w 900 /root/e2e/LOCK.display bash $L/fullshot.sh $D/screen-3-1024x768.png 'Notepad'
echo "--- gui-agent log after restoring"
$L/wps e2e-l7-win 30 < $L/wintests/l7b-guilog.ps1
echo "--- dom0 GUI daemon log ($glog), new lines"
tail -n +$((n0+1)) $glog
pgrep -af "qubes-guid -N e2e-l7-win" | cut -c1-110
printf '%s\n' 'Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force' | $L/wps e2e-l7-win
