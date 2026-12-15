#!/usr/bin/env bash
set -uo pipefail
TAG=$1
HERE=$(cd "$(dirname "$0")" && pwd)
W=${WIN_QUBE:-win11}
LD=$HERE/logs; mkdir -p "$LD"
exec > >(tee -a "$LD/after-$TAG.log") 2>&1
ts() { date -u +%FT%TZ; }
enc() { printf '%s' "$1" | iconv -f UTF-8 -t UTF-16LE | base64 -w0; }
wps() { qvm-run -u SYSTEM -p "$W" "powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -OutputFormat Text -EncodedCommand $(enc "\$ProgressPreference='SilentlyContinue'; $1")" 2>&1 | tr -d '\r'; }
wait_win() { for _ in $(seq 1 150); do qvm-run -u SYSTEM -p "$W" whoami >/dev/null 2>&1 && return 0; sleep 2; done; echo "$(ts) TIMEOUT qrexec $W"; return 1; }
echo "=== $(ts) state after run $TAG ==="
echo "QUBE_STATE_BEFORE_START=$(qvm-ls --raw-data --fields STATE "$W" 2>/dev/null | tail -1)"
qvm-start --skip-if-running "$W"; wait_win || exit 1
wps "Get-WinEvent -FilterHashtable @{LogName='System'; StartTime=(Get-Date).AddMinutes(-20)} -EA SilentlyContinue | Where-Object { \$_.Id -in 41,1001,6008 } | Select-Object TimeCreated,Id,ProviderName,Message | Format-List | Out-String -Width 220"
wps "Get-ChildItem C:\\Windows\\Minidump,C:\\Windows\\MEMORY.DMP -EA SilentlyContinue | ForEach-Object { 'DUMP ' + \$_.Name + ' bytes=' + \$_.Length + ' written=' + \$_.LastWriteTimeUtc.ToString('o') }"
wps "Get-ChildItem C:\\Windows\\System32\\drivers\\xenvbd.sys | ForEach-Object { 'DRIVER ' + \$_.Name + ' ver=' + \$_.VersionInfo.FileVersion + ' sha256=' + (Get-FileHash \$_.FullName).Hash.ToLower() }; verifier.exe /querysettings | Select-String -Pattern 'Verifier Flags|No drivers' | ForEach-Object { 'VERIFIER ' + \$_.Line.Trim() }"
echo "=== $(ts) after $TAG DONE ==="
