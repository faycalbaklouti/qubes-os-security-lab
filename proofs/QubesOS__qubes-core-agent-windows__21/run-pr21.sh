#!/bin/bash
# run-pr21.sh <tag> : qubes.OpenInVM (vm-file-editor) scenario, caller e2e-l7-mgmt -> e2e-l7-win
T=$1; D=/root/e2e/L7/runs/pr21-$T; mkdir -p $D; Q=/root/e2e/L7/qw; L=/root/e2e/L7
exec > >(tee $D/run.log) 2>&1
bash /root/e2e/L7/guistart.sh e2e-l7-win
echo "=== pr21 $T $(date -u +%FT%TZ)"
$L/wps e2e-l7-win kill < $L/procs.ps1
printf '%s\n' '"vm-file-editor.exe sha256: " + (Get-FileHash "C:\Program Files\Qubes Tools\qubes-rpc-services\vm-file-editor.exe").Hash.ToLower()' | $L/wps e2e-l7-win
$Q qvm-run -q --pass-io e2e-l7-mgmt 'mkdir -p t21 && printf "@echo off\r\nwhoami > C:\\Users\\Public\\l7-payload-ran.txt\r\nstart calc.exe\r\n" > t21/payload.bat && printf "original line\r\n" > t21/notes.txt && ls -l t21 && sha256sum t21/*'
for f in payload.bat notes.txt; do
  echo "--- e2e-l7-mgmt: qvm-open-in-vm e2e-l7-win $f"
  $Q qvm-run -q --pass-io e2e-l7-mgmt "timeout 300 qvm-open-in-vm e2e-l7-win t21/$f; echo qvm-open-in-vm exit code: \$?; echo content now:; cat t21/$f" > $D/open-$f.log 2>&1 & opid=$!
  sleep 25
  echo "--- e2e-l7-win while the request is open"
  $L/wps e2e-l7-win < $L/procs.ps1
  printf '%s\n' 'Get-ChildItem $env:TEMP -Recurse -Include payload.bat,notes.txt -ErrorAction SilentlyContinue | ForEach-Object { "temp file: " + $_.FullName }' | $L/wps e2e-l7-win
  flock -w 900 /root/e2e/LOCK.display bash $L/shotwin.sh $D/screen-$f.png
  if [ -x $L/pr21-edit.sh ] && [ $f = notes.txt ]; then flock -w 900 /root/e2e/LOCK.display bash $L/pr21-edit.sh $D; fi
  $L/wps e2e-l7-win kill < $L/procs.ps1
  wait $opid
  cat $D/open-$f.log
done
