#!/bin/bash
# reg.sh <tag>: normal-use regression in e2e-l7-win: VMShell, Filecopy (wps), a GUI app
# (notepad via qvm-run) with a full-screen capture; log + png in runs/reg-<tag>
T=$1; D=/root/e2e/L7/runs/reg-$T; mkdir -p $D; L=/root/e2e/L7; Q=$L/qw
exec > >(tee $D/run.log) 2>&1
echo "=== regression $T $(date -u +%FT%TZ)"
echo "--- qvm-run --pass-io e2e-l7-win 'ver' (qubes.VMShell)"
$Q qvm-run --pass-io e2e-l7-win "ver" 2>&1 | grep -i "version"
echo "--- qubes.Filecopy dom0->mgmt->win and file hashes (wps)"
printf '%s\n' '"files in use:"' 'foreach($p in "C:\Windows\System32\windows-utils.dll","C:\Program Files\Qubes Tools\bin\qrexec-agent.exe","C:\Program Files\Qubes Tools\bin\gui-agent.exe","C:\Program Files\Qubes Tools\qubes-rpc-services\open-url.exe","C:\Program Files\Qubes Tools\qubes-rpc-services\vm-file-editor.exe"){ "  {0} {1}" -f (Get-FileHash $p).Hash.ToLower(),(Split-Path $p -Leaf) }' 'Get-Service QrexecAgent,QubesGuiWatchdog,QubesDB* | ForEach-Object { "  service " + $_.Name + "=" + $_.Status }' | $L/wps e2e-l7-win
echo "--- GUI: qvm-run e2e-l7-win notepad (seamless window), full-screen capture"
$Q qvm-run -q e2e-l7-win "notepad C:\\Users\\Public\\l7b-reg.txt" &
sleep 15
flock -w 900 /root/e2e/LOCK.display bash $L/fullshot.sh $D/screen.png 'notepad|Notepad|l7b-reg'
printf '%s\n' 'Get-Process notepad -ErrorAction SilentlyContinue | ForEach-Object { "notepad pid=" + $_.Id + " title=" + $_.MainWindowTitle }' 'Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force' | $L/wps e2e-l7-win
wait
