#!/usr/bin/env bash
# usage: arms.sh <arm> <variant>: put <variant> (stock, upstream or pr19) in the Windows qube, restart it, run the normal-use checks
# and the #19 scenario; the log goes to /root/e2e/RV3W/runs/<arm>.log
set -uo pipefail
D=/root/e2e/RV3W; VM=e2e-rv3w-win; ARM=$1; V=$2
mkdir -p $D/runs; exec > >(tee $D/runs/$ARM.log) 2>&1
enc() { printf '%s' "$1" | iconv -f UTF-8 -t UTF-16LE | base64 -w0; }
echo "=== pr19 $ARM ($V) $(date -u +%FT%TZ) dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) KSM run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a)"
if [ "$V" != current ]; then
  bash $D/wpush.sh $D/rv3-swap.ps1 'C:\rv3w\rv3-swap.ps1' | grep -E '^[0-9a-f]{64}'
  qvm-run -u SYSTEM -p $VM "powershell -NoProfile -NonInteractive -EncodedCommand $(enc "Remove-Item C:\\rv3w\\swap.log -ErrorAction SilentlyContinue; \$a = New-ScheduledTaskAction -Execute powershell.exe -Argument '-NoProfile -ExecutionPolicy Bypass -File C:\\rv3w\\rv3-swap.ps1 -v $V'; Register-ScheduledTask -TaskName rv3wswap -Action \$a -User SYSTEM -RunLevel Highest -Force | Out-Null; Start-ScheduledTask -TaskName rv3wswap; 'swap task started'")" < /dev/null | tr -d '\r'
  ok=no
  for i in $(seq 1 30); do sleep 5; timeout 30 qvm-run -u SYSTEM -p $VM "cmd /c findstr SWAP_DONE C:\\rv3w\\swap.log" < /dev/null 2>/dev/null | tr -d '\r' | grep -q "SWAP_DONE $V" && { ok=yes; break; }; done
  [ $ok = yes ] || { echo "SWAP FAILED: no 'SWAP_DONE $V' in C:\\rv3w\\swap.log"; exit 1; }
  echo "--- restart the qube so every Qubes service uses the swapped files"
  qvm-shutdown --wait --timeout 240 $VM || { echo "shutdown timed out, killing"; qvm-kill $VM; }
  qvm-start $VM; echo "start rc=$?"
  sp=$(pgrep -u user -x xfce4-session | head -1)
  XENV=$(tr '\0' '\n' < /proc/"$sp"/environ | grep -E '^(DISPLAY|XAUTHORITY)=' | sed 's/^/export /;s/$/;/' | tr '\n' ' ')
  su user -s /bin/bash -c "$XENV nohup /usr/bin/qubes-guid -N $VM -c 0xcc0000 -l 1 -q -d $(xl domid $VM) > /tmp/rv3w-guid.log 2>&1 &"
  for i in $(seq 1 36); do timeout 20 qvm-run -u SYSTEM -p $VM "cmd /c echo qrexec-ok" < /dev/null 2>/dev/null | grep -q qrexec-ok && { echo "qrexec answers at $(date -u +%T)"; break; }; sleep 10; done
  sleep 20
  qvm-run -u SYSTEM --pass-io $VM "powershell -NoProfile -Command \"Get-Content C:\\rv3w\\swap.log -Tail 4\"" < /dev/null 2>/dev/null | tr -d '\r'
fi
echo "--- normal use: qubes.VMShell"
qvm-run --pass-io $VM "ver" < /dev/null 2>&1 | tr -d '\r' | grep -i version
echo "--- normal use: the boot-time qubes.NotifyTools call by advertise-tools (SYSTEM) and the services"
bash $D/wrun.sh SYSTEM $D/rv3-boot.ps1
echo "--- normal use: a seamless GUI window (qvm-run notepad), listed by the window manager in dom0"
bash $D/gui-check.sh
echo "--- the #19 scenario"
bash $D/wrun.sh user $D/rv3-scenario.ps1 -tag $ARM
echo "--- the #19 identification-level cases"
bash $D/wrun.sh user $D/rv3-ident-cases.ps1 -tag $ARM
echo "=== done $ARM $(date -u +%FT%TZ)"
