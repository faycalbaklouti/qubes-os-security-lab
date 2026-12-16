#!/usr/bin/env bash
# usage: arms.sh <arm> <variant>: put <variant> (stock, upstream or pr19) in the Windows qube, restart it, run the normal-use checks
# and the #19 scenario; the log goes to /root/e2e/RV3W/runs/<arm>.log
set -uo pipefail
D=/root/e2e/RV3W; VM=e2e-rv3w-win; ARM=$1; V=$2
mkdir -p $D/runs; exec > >(tee $D/runs/$ARM.log) 2>&1
enc() { printf '%s' "$1" | iconv -f UTF-8 -t UTF-16LE | base64 -w0; }
echo "=== pr19 $ARM ($V) $(date -u +%FT%TZ) dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) KSM run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a)"
if [ "$V" != current ]; then
  qvm-run -u SYSTEM -p $VM "powershell -NoProfile -NonInteractive -EncodedCommand $(enc "\$a = New-ScheduledTaskAction -Execute powershell.exe -Argument '-NoProfile -ExecutionPolicy Bypass -File C:\\rv3w\\rv3-swap.ps1 -v $V'; Register-ScheduledTask -TaskName rv3wswap -Action \$a -User SYSTEM -RunLevel Highest -Force | Out-Null; Start-ScheduledTask -TaskName rv3wswap; 'swap task started'")" < /dev/null | tr -d '\r'
  for i in $(seq 1 30); do sleep 5; qvm-run -u SYSTEM -p $VM "cmd /c findstr SWAP_DONE C:\\rv3w\\swap.log" < /dev/null 2>/dev/null | tr -d '\r' | grep -q "SWAP_DONE $V" && break; done
  echo "--- restart the qube so every Qubes service uses the swapped files"
  qvm-shutdown --wait --timeout 240 $VM || { echo "shutdown timed out, killing"; qvm-kill $VM; }
  qvm-start $VM; echo "start rc=$?"
  for i in $(seq 1 36); do timeout 20 qvm-run -u SYSTEM -p $VM "cmd /c echo qrexec-ok" < /dev/null 2>/dev/null | grep -q qrexec-ok && { echo "qrexec answers at $(date -u +%T)"; break; }; sleep 10; done
  sleep 20
  qvm-run -u SYSTEM -p $VM "cmd /c type C:\\rv3w\\swap.log" < /dev/null 2>/dev/null | tr -d '\r' | tail -4
fi
echo "--- normal use: qubes.VMShell"
qvm-run --pass-io $VM "ver" < /dev/null 2>&1 | tr -d '\r' | grep -i version
echo "--- normal use: the boot-time qubes.NotifyTools call by advertise-tools (SYSTEM) and the services"
bash $D/wrun.sh SYSTEM $D/rv3-boot.ps1
echo "--- normal use: a seamless GUI window (qvm-run notepad), listed by the window manager in dom0"
qvm-run -q $VM "notepad C:\\rv3w\\$ARM.txt" < /dev/null &
sleep 15
DISPLAY=:0 XAUTHORITY=$(ls /home/*/.Xauthority 2>/dev/null | head -1) timeout 5 wmctrl -l 2>/dev/null | grep -i -E "$VM.*notepad|notepad.*$VM|\\[$VM\\]" | cut -c12- | head -3
qvm-run -u SYSTEM -p $VM "powershell -NoProfile -Command \"Get-Process notepad -ErrorAction SilentlyContinue | ForEach-Object { 'notepad pid=' + \$_.Id + ' title=' + \$_.MainWindowTitle; Stop-Process -Id \$_.Id -Force }\"" < /dev/null 2>&1 | tr -d '\r'
wait
echo "--- the #19 scenario"
bash $D/wrun.sh user $D/rv3-scenario.ps1 -tag $ARM
echo "=== done $ARM $(date -u +%FT%TZ)"
