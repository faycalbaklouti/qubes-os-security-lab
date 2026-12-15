#!/usr/bin/env bash
# EXP-U33-ver F01 live run on perf3bm dom0. usage: run_f01.sh <tag> <mutate:yes|no> <phases:write|write,read>
set -uo pipefail
TAG=$1; MUTATE=$2; PHASES=$3
W=e2e-u33v-win; B=e2e-u33v-blk; P=/root/e2e/EXP-U33-ver/poc
LD=/root/e2e/EXP-U33-ver/logs; mkdir -p "$LD"
LOG=$LD/f01-$TAG.log
exec > >(tee -a "$LOG") 2>&1
ts() { date -u +%FT%TZ; }
enc() { printf '%s' "$1" | iconv -f UTF-8 -t UTF-16LE | base64 -w0; }
wps() { qvm-run -u SYSTEM -p "$W" "powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -OutputFormat Text -EncodedCommand $(enc "\$ProgressPreference='SilentlyContinue'; $1")" 2>&1 | tr -d '\r'; }
push() { qvm-run -u SYSTEM --pass-io "$W" "powershell -NoProfile -NonInteractive -OutputFormat Text -EncodedCommand $(enc "\$ProgressPreference='SilentlyContinue'; New-Item -ItemType Directory -Force C:\\u33v | Out-Null; \$s=[Console]::OpenStandardInput(); \$f=[IO.File]::Create('C:\\u33v\\$2'); \$s.CopyTo(\$f); \$f.Close()")" < "$1" >/dev/null 2>&1; }
alive() { qvm-check --running "$W" >/dev/null 2>&1; }
wait_win() { for _ in $(seq 1 90); do qvm-run -u SYSTEM -p "$W" whoami >/dev/null 2>&1 && return 0; sleep 2; done; echo "$(ts) TIMEOUT qrexec $W"; return 1; }
wait_file() { for _ in $(seq 1 "$2"); do alive || { echo "$(ts) WINDOWS_NOT_RUNNING"; return 2; }; r=$(wps "if (Test-Path '$1') { 'FOUND_FILE_OK' }"); printf '%s\n' "$r" | grep -qx 'FOUND_FILE_OK' && return 0; sleep 2; done; return 1; }

echo "=== EXP-U33-ver F01 run tag=$TAG mutate=$MUTATE phases=$PHASES $(ts) ==="
echo "HOST=$(hostname) BOOT_ID=$(cat /proc/sys/kernel/random/boot_id) KSM_RUN=$(cat /sys/kernel/mm/ksm/run)"
xl info | grep -E '^(xen_version|release)'
rpm -q qubes-core-dom0 xen-hypervisor qubes-windows-tools 2>/dev/null

qvm-check "$B" >/dev/null 2>&1 || { qvm-create --class AppVM --template fedora-44-xfce --label orange "$B"; qvm-prefs "$B" netvm ""; }
qvm-start --skip-if-running "$B"
for dev in $(qvm-block list "$W" 2>/dev/null | awk -v b="$B:" '$1 ~ ("^" b) {print $1}'); do
  qvm-block detach "$W" "$dev" 2>&1 || true
done
sleep 2
for f in make_image.py backend_scan.py xs_write.py; do qvm-run -q -u root --pass-io "$B" "cat > /home/user/$f" < "$P/$f"; done
LOOP=$(qvm-run -u root -p "$B" "losetup -D; rm -f /home/user/u33v.img; python3 /home/user/make_image.py /home/user/u33v.img >&2; losetup -f --show /home/user/u33v.img" | tail -1)
LOOP=${LOOP#/dev/}
echo "BACKEND_LOOP=$LOOP"

qvm-start --skip-if-running "$W"; wait_win || exit 1
wps "Stop-ScheduledTask -TaskName u33v-victim,u33v-trigger-write,u33v-trigger-read -EA SilentlyContinue; Get-CimInstance Win32_Process -Filter \"Name='powershell.exe'\" | Where-Object { \$_.CommandLine -match 'victim\.ps1|trigger\.ps1' } | ForEach-Object { Stop-Process -Id \$_.ProcessId -Force -EA SilentlyContinue }" >/dev/null 2>&1 || true
for f in victim.ps1 trigger.ps1 task.ps1; do push "$P/$f" "$f"; done
wps "Remove-Item C:\\u33v\\*.log,C:\\u33v\\go-*,C:\\u33v\\*.done -EA SilentlyContinue; Get-ChildItem C:\\Windows\\System32\\drivers\\xenvbd.sys,C:\\Windows\\System32\\drivers\\xenbus.sys | ForEach-Object { 'DRIVER ' + \$_.Name + ' ver=' + \$_.VersionInfo.FileVersion + ' sha256=' + (Get-FileHash \$_.FullName).Hash }; 'OS ' + (Get-CimInstance Win32_OperatingSystem).Version; verifier.exe /querysettings | Select-String -Pattern 'Verifier Flags|Verified Drivers|No drivers' -Context 0,2 | Out-String"

qvm-block attach "$W" "$B:$LOOP" || { echo "ATTACH_FAILED"; exit 1; }
WINID=$(xl domid "$W"); BLKID=$(xl domid "$B")
DEVID=$(xenstore-list "/local/domain/$BLKID/backend/vbd/$WINID" | tail -1)
BP=/local/domain/$BLKID/backend/vbd/$WINID/$DEVID
for _ in $(seq 1 15); do [ "$(xenstore-read "$BP/state" 2>/dev/null || echo 0)" = "4" ] && break; sleep 1; done
echo "WINID=$WINID BLKID=$BLKID DEVID=$DEVID sector-size=$(xenstore-read $BP/sector-size 2>/dev/null || echo missing) sectors=$(xenstore-read $BP/sectors 2>/dev/null || echo missing) state=$(xenstore-read $BP/state 2>/dev/null || echo missing)"
DISK=""
for _ in $(seq 1 30); do DISK=$(wps "\$d=(Get-Disk | Where-Object Size -eq 134217728 | Select-Object -First 1); if (\$d) { 'DISKNUM=' + \$d.Number }" | sed -n 's/^DISKNUM=\([0-9][0-9]*\)$/\1/p' | tail -1); [ -n "$DISK" ] && break; sleep 2; done
echo "WINDOWS_DISK_NUMBER=$DISK"
[ -n "$DISK" ] || { echo "NO_WINDOWS_DISK"; exit 1; }
wps "Get-Disk -Number $DISK | Format-List Number,FriendlyName,Size,LogicalSectorSize,PhysicalSectorSize,PartitionStyle | Out-String"

wps "& C:\\u33v\\task.ps1 -Name u33v-victim -Script C:\\u33v\\victim.ps1 -ArgLine '-Minutes 20'"
wait_file 'C:\u33v\victim.log' 60 || echo "$(ts) VICTIM_LOG_MISSING"
wps "Get-Content C:\\u33v\\victim.log"

for PH in ${PHASES//,/ }; do
  echo "=== $(ts) PHASE $PH ==="
  wps "& C:\\u33v\\task.ps1 -Name u33v-trigger-$PH -Script C:\\u33v\\trigger.ps1 -ArgLine '-Disk $DISK -Phase $PH'"
  for _ in $(seq 1 30); do r=$(wps "if ((Test-Path C:\\u33v\\trigger-$PH.log) -and (Select-String -Path C:\\u33v\\trigger-$PH.log -Pattern WAITING_FOR -Quiet)) { 'TRIG_WAITING_OK' }"); printf '%s\n' "$r" | grep -qx 'TRIG_WAITING_OK' && break; sleep 2; done
  if [ "$MUTATE" = yes ] && [ "$(xenstore-read $BP/sector-size)" != 4096 ]; then
    echo "--- $(ts) MUTATION FROM INSIDE THE BACKEND QUBE $B (root) ---"
    qvm-run -u root -p "$B" "echo backend-qube=\$(hostname) user=\$(id -un); if command -v xenstore-write >/dev/null; then xenstore-write backend/vbd/$WINID/$DEVID/sector-size 4096 && echo XS_WRITE_OK tool=xenstore-write; else python3 /home/user/xs_write.py backend/vbd/$WINID/$DEVID/sector-size 4096; fi"
    echo "DOM0_VIEW $BP/sector-size=$(xenstore-read $BP/sector-size)"
    sleep 3
  fi
  wps "New-Item -ItemType File -Force C:\\u33v\\go-$PH | Out-Null; 'GO_SET'"
  wait_file "C:\\u33v\\trigger-$PH.done" 60; rc=$?
  echo "TRIGGER_WAIT_RC=$rc phase=$PH alive=$(alive && echo yes || echo no)"
  xl list "$W" 2>&1 | tail -1
  if alive; then
    wps "Get-Content C:\\u33v\\trigger-$PH.log"
    sleep 3
    wps "Get-Content C:\\u33v\\victim.log | Select-Object -Last 6"
  fi
  echo "--- $(ts) BACKEND VIEW OF ITS OWN IMAGE (in $B) ---"
  qvm-run -u root -p "$B" "sync; python3 /home/user/backend_scan.py /home/user/u33v.img"
done

if alive; then
  wps "Stop-ScheduledTask -TaskName u33v-victim,u33v-trigger-write,u33v-trigger-read -EA SilentlyContinue; Get-CimInstance Win32_Process -Filter \"Name='powershell.exe'\" | Where-Object { \$_.CommandLine -match 'victim\.ps1|trigger\.ps1' } | ForEach-Object { Stop-Process -Id \$_.ProcessId -Force -EA SilentlyContinue }" >/dev/null 2>&1 || true
  wps "Get-WinEvent -FilterHashtable @{LogName='System'; StartTime=(Get-Date).AddMinutes(-30)} -EA SilentlyContinue | Where-Object { \$_.ProviderName -match 'disk|xen|WER|BugCheck|Kernel-Power' -or \$_.Id -in 41,51,153,1001,6008 } | Select-Object -First 12 TimeCreated,Id,ProviderName,Message | Format-List | Out-String -Width 200"
  wps "Get-ChildItem C:\\Windows\\Minidump -EA SilentlyContinue | Select-Object Name,Length,LastWriteTime | Out-String"
fi
qvm-block detach "$W" "$B:$LOOP" 2>&1 || true
qvm-run -u root -p "$B" "losetup -d /dev/$LOOP" 2>&1 || true
echo "=== $(ts) END tag=$TAG ==="
