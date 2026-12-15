#!/usr/bin/env bash
set -euo pipefail
ACTION=$1
W=e2e-u33v-win
D=/root/e2e/EXP-U33-ver/patched
LD=/root/e2e/EXP-U33-ver/logs
mkdir -p "$LD"
LOG="$LD/swap-$ACTION.log"
exec > >(tee -a "$LOG") 2>&1

ts() { date -u +%FT%TZ; }
enc() { printf '%s' "$1" | iconv -f UTF-8 -t UTF-16LE | base64 -w0; }
wps() { qvm-run -u SYSTEM -p "$W" "powershell -NoProfile -ExecutionPolicy Bypass -EncodedCommand $(enc "$1")" 2>&1 | tr -d '\r'; }
push() { qvm-run -u SYSTEM --pass-io "$W" "powershell -NoProfile -EncodedCommand $(enc "New-Item -ItemType Directory -Force C:\\u33v | Out-Null; \$s=[Console]::OpenStandardInput(); \$f=[IO.File]::Create('C:\\u33v\\$2'); \$s.CopyTo(\$f); \$f.Close()")" < "$1" >/dev/null 2>&1; }
wait_win() { for _ in $(seq 1 90); do qvm-run -u SYSTEM -p "$W" whoami >/dev/null 2>&1 && return 0; sleep 2; done; echo "$(ts) TIMEOUT qrexec $W"; return 1; }

echo "=== $(ts) swap_f01.sh action=$ACTION ==="
echo "HOST=$(hostname) BOOT_ID=$(cat /proc/sys/kernel/random/boot_id) KSM_RUN=$(cat /sys/kernel/mm/ksm/run)"
qvm-start --skip-if-running "$W"
wait_win

if [ "$ACTION" = "install" ]; then
  push "$D/u33-built.zip" "u33-built.zip"
  push "$D/win_u33_install_signed.ps1" "win_u33_install_signed.ps1"
  wps "& C:\u33v\win_u33_install_signed.ps1 -PkgZip C:\u33v\u33-built.zip"
elif [ "$ACTION" = "revert" ]; then
  push "$D/win_u33_revert_stock.ps1" "win_u33_revert_stock.ps1"
  wps "& C:\u33v\win_u33_revert_stock.ps1"
else
  echo "Unknown action: $ACTION" >&2
  exit 2
fi

echo "$(ts) shutting down $W for reboot"
qvm-shutdown --wait --timeout 180 "$W"
echo "$(ts) starting $W after $ACTION"
qvm-start "$W"
wait_win
wps "Get-ChildItem C:\Windows\System32\drivers\xenvbd.sys,C:\Windows\System32\drivers\xenbus.sys | ForEach-Object { 'POST_SWAP ' + \$_.Name + ' ver=' + \$_.VersionInfo.FileVersion + ' sha256=' + (Get-FileHash \$_.FullName).Hash.ToLower() + ' sig=' + (Get-AuthenticodeSignature \$_.FullName).Status }"
echo "=== $(ts) swap_f01.sh action=$ACTION DONE ==="
