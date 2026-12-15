#!/usr/bin/env bash
set -uo pipefail
ACTION=$1
HERE=$(cd "$(dirname "$0")" && pwd)
W=${WIN_QUBE:-win11}
LD=$HERE/logs; mkdir -p "$LD"
exec > >(tee -a "$LD/verifier-$ACTION.log") 2>&1
ts() { date -u +%FT%TZ; }
enc() { printf '%s' "$1" | iconv -f UTF-8 -t UTF-16LE | base64 -w0; }
wps() { qvm-run -u SYSTEM -p "$W" "powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -OutputFormat Text -EncodedCommand $(enc "\$ProgressPreference='SilentlyContinue'; $1")" 2>&1 | tr -d '\r'; }
wait_win() { for _ in $(seq 1 120); do qvm-run -u SYSTEM -p "$W" whoami >/dev/null 2>&1 && return 0; sleep 2; done; echo "$(ts) TIMEOUT qrexec $W"; return 1; }
echo "=== $(ts) Driver Verifier $ACTION ==="
qvm-start --skip-if-running "$W"; wait_win || exit 1
if [ "$ACTION" = on ]; then
  wps "verifier.exe /standard /driver ${VERIFIER_DRIVERS:-xenvbd.sys} | Out-String"
else
  wps "verifier.exe /reset | Out-String"
fi
qvm-shutdown --wait --timeout 240 "$W" || { echo "$(ts) shutdown timed out, killing"; qvm-kill "$W"; }
qvm-start "$W" || { echo "START_FAILED"; exit 1; }
wait_win || exit 1
wps "verifier.exe /querysettings | Select-String -Pattern 'Verifier Flags|No drivers|xen' | ForEach-Object { 'VERIFIER ' + \$_.Line.Trim() }; Get-ChildItem C:\\Windows\\System32\\drivers\\xenvbd.sys | ForEach-Object { 'DRIVER ' + \$_.Name + ' ver=' + \$_.VersionInfo.FileVersion + ' sha256=' + (Get-FileHash \$_.FullName).Hash.ToLower() }"
echo "=== $(ts) Driver Verifier $ACTION DONE ==="
