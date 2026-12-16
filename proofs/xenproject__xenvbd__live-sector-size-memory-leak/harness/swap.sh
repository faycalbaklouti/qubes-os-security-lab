#!/usr/bin/env bash
set -uo pipefail
ACTION=$1; VARIANT=${2:-}
HERE=$(cd "$(dirname "$0")" && pwd)
W=${WIN_QUBE:-win11}
LD=$HERE/logs; mkdir -p "$LD"
LOG=$LD/swap-$ACTION${VARIANT:+-$VARIANT}.log
exec > >(tee -a "$LOG") 2>&1
ts() { date -u +%FT%TZ; }
enc() { printf '%s' "$1" | iconv -f UTF-8 -t UTF-16LE | base64 -w0; }
wps() { qvm-run -u SYSTEM -p "$W" "powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -OutputFormat Text -EncodedCommand $(enc "\$ProgressPreference='SilentlyContinue'; $1")" 2>&1 | tr -d '\r'; }
push() { qvm-run -u SYSTEM --pass-io "$W" "powershell -NoProfile -NonInteractive -OutputFormat Text -EncodedCommand $(enc "\$ProgressPreference='SilentlyContinue'; New-Item -ItemType Directory -Force C:\\sgtest | Out-Null; \$s=[Console]::OpenStandardInput(); \$f=[IO.File]::Create('C:\\sgtest\\$2'); \$s.CopyTo(\$f); \$f.Close()")" < "$1" >/dev/null 2>&1; }
wait_win() { for _ in $(seq 1 120); do qvm-run -u SYSTEM -p "$W" whoami >/dev/null 2>&1 && return 0; sleep 2; done; echo "$(ts) TIMEOUT qrexec $W"; return 1; }

echo "=== $(ts) swap action=$ACTION variant=${VARIANT:-stock} ==="
qvm-start --skip-if-running "$W"
wait_win || exit 1
push "$HERE/swap_guest.ps1" swap_guest.ps1
if [ "$ACTION" = install ]; then
  SRC=$HERE/built/$VARIANT/xenvbd.sys
  echo "BUILD_FILE variant=$VARIANT sha256=$(sha256sum "$SRC" | cut -d' ' -f1) size=$(stat -c %s "$SRC")"
  push "$SRC" "xenvbd-$VARIANT.sys"
  wps "& C:\\sgtest\\swap_guest.ps1 -Action install -Sys C:\\sgtest\\xenvbd-$VARIANT.sys"
else
  wps "& C:\\sgtest\\swap_guest.ps1 -Action revert"
fi
echo "$(ts) restarting $W"
qvm-shutdown --wait --timeout 240 "$W" || { echo "$(ts) shutdown timed out, killing"; qvm-kill "$W"; }
qvm-start "$W" || { echo "START_FAILED"; exit 1; }
wait_win || exit 1
OUT=$(wps "Get-ChildItem C:\\Windows\\System32\\drivers\\xenvbd.sys | ForEach-Object { 'POST_SWAP ' + \$_.Name + ' ver=' + \$_.VersionInfo.FileVersion + ' sha256=' + (Get-FileHash \$_.FullName).Hash.ToLower() + ' sig=' + (Get-AuthenticodeSignature \$_.FullName).Status }; sc.exe query xenvbd | Select-String STATE | ForEach-Object { 'SERVICE xenvbd ' + \$_.Line.Trim() }")
printf '%s\n' "$OUT"
printf '%s\n' "$OUT" | grep -q '^POST_SWAP' || { echo "POST_SWAP_CHECK_FAILED"; exit 1; }
echo "=== $(ts) swap action=$ACTION DONE ==="
