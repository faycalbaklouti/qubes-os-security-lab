#!/usr/bin/env bash
TAG=$1
D=/root/e2e/EXP-U33-F01-FABLE/v2
W=e2e-u33f-win; B=e2e-u33f-blk
LOG=$D/logs/steps-$TAG.log
exec > >(tee -a "$LOG") 2>&1
ts() { date -u +%FT%TZ; }
enc() { printf '%s' "$1" | iconv -f UTF-8 -t UTF-16LE | base64 -w0; }
wps() { timeout 90 qvm-run -u SYSTEM -p "$W" "powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -OutputFormat Text -EncodedCommand $(enc "\$ProgressPreference='SilentlyContinue'; $1")" 2>&1 | tr -d '\r' | grep -a -v -E "EncodedCommand|Microsoft Corporation|Microsoft Windows \\[" | grep -a .; }
push() { timeout 90 qvm-run -u SYSTEM --pass-io "$W" "powershell -NoProfile -NonInteractive -OutputFormat Text -EncodedCommand $(enc "\$ProgressPreference='SilentlyContinue'; New-Item -ItemType Directory -Force C:\\sgtest | Out-Null; \$s=[Console]::OpenStandardInput(); \$f=[IO.File]::Create('C:\\sgtest\\$2'); \$s.CopyTo(\$f); \$f.Close()")" < "$1" >/dev/null 2>&1; echo "push $2 rc=$?"; }
alive() { for i in 1 2 3; do if timeout 20 qvm-run -u SYSTEM -p "$W" whoami >/dev/null 2>&1; then r=ok; else r=NO_ANSWER; fi; echo "$(ts) after[$1] qrexec=$r cpu_s=$(xl list "$W" | awk 'NR==2{print $6}')"; [ "$r" = ok ] || return 1; sleep 4; done; }
echo "=== $(ts) steps $TAG ==="
wps "Get-ChildItem C:\\Windows\\System32\\drivers\\xenvbd.sys | ForEach-Object { 'DRIVER ' + \$_.Name + ' ver=' + \$_.VersionInfo.FileVersion }; verifier.exe /querysettings | Select-String -Pattern 'Verifier Flags|No drivers' | ForEach-Object { 'VERIFIER ' + \$_.Line.Trim() }"
alive query || exit 1
wps "Stop-ScheduledTask -TaskName sgtest-victim,sgtest-trigger-write,sgtest-trigger-read -EA SilentlyContinue; Get-CimInstance Win32_Process -Filter \"Name='powershell.exe'\" | Where-Object { \$_.CommandLine -match 'victim\\.ps1|trigger\\.ps1' } | ForEach-Object { Stop-Process -Id \$_.ProcessId -Force -EA SilentlyContinue }; 'STOP_TASKS_DONE'"
alive stop-tasks || exit 1
for f in victim.ps1 trigger.ps1 task.ps1; do push "$D/poc/$f" "$f"; done
alive push-files || exit 1
wps "Remove-Item C:\\sgtest\\*.log,C:\\sgtest\\go-*,C:\\sgtest\\*.done -EA SilentlyContinue; 'CLEAN_DONE'"
alive clean || exit 1
qvm-start --skip-if-running "$B"
LOOP=$(qvm-run -u root -p "$B" "losetup -D; rm -f /home/user/disk.img; truncate -s 128M /home/user/disk.img; losetup -f --show /home/user/disk.img" | tail -1); LOOP=${LOOP#/dev/}
echo "$(ts) attaching $B:$LOOP"
qvm-block attach "$W" "$B:$LOOP"; echo "attach rc=$?"
WINID=$(xl domid "$W"); BLKID=$(xl domid "$B")
for _ in $(seq 1 15); do st=$(xenstore-read "/local/domain/$BLKID/backend/vbd/$WINID/51840/state" 2>/dev/null || echo 0); [ "$st" = 4 ] && break; sleep 1; done
echo "$(ts) backend state=$st"
alive attach || exit 1
wps "Get-Disk | ForEach-Object { 'DISK ' + \$_.Number + ' size=' + \$_.Size + ' lss=' + \$_.LogicalSectorSize }"
alive get-disk || exit 1
echo "=== $(ts) steps $TAG ALL_OK ==="
