#!/usr/bin/env bash
TAG=$1; SECS=${2:-180}
D=/root/e2e/EXP-U33-F01-FABLE/v2
W=e2e-u33f-win
LOG=$D/logs/watch-$TAG.log
exec > >(tee -a "$LOG") 2>&1
ts() { date -u +%FT%TZ; }
enc() { printf '%s' "$1" | iconv -f UTF-8 -t UTF-16LE | base64 -w0; }
echo "=== $(ts) watch $TAG ==="
if qvm-check --running "$W" >/dev/null 2>&1; then echo "$(ts) killing the unresponsive qube"; qvm-kill "$W"; sleep 3; fi
qvm-start "$W" || { echo START_FAILED; exit 1; }
echo "$(ts) started"
ok=0
for _ in $(seq 1 60); do timeout 20 qvm-run -u SYSTEM -p "$W" whoami >/dev/null 2>&1 && { ok=1; break; }; sleep 2; done
echo "$(ts) first_qrexec_ok=$ok"
timeout 60 qvm-run -u SYSTEM -p "$W" "powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -OutputFormat Text -EncodedCommand $(enc "\$ProgressPreference='SilentlyContinue'; Get-ChildItem C:\\Windows\\System32\\drivers\\xenvbd.sys | ForEach-Object { 'DRIVER ' + \$_.Name + ' ver=' + \$_.VersionInfo.FileVersion }; verifier.exe /querysettings | Select-String -Pattern 'Verifier Flags|No drivers' | ForEach-Object { 'VERIFIER ' + \$_.Line.Trim() }")" 2>&1 | tr -d '\r' | grep -E "^(DRIVER|VERIFIER)"
end=$(( $(date +%s) + SECS ))
while [ "$(date +%s)" -lt "$end" ]; do
  if timeout 20 qvm-run -u SYSTEM -p "$W" whoami >/dev/null 2>&1; then r=ok; else r=NO_ANSWER; fi
  echo "$(ts) qrexec=$r cpu_s=$(xl list "$W" 2>/dev/null | awk 'NR==2{print $6}') state=$(xl list "$W" 2>/dev/null | awk 'NR==2{print $5}')"
  sleep 8
done
echo "=== $(ts) watch $TAG DONE ==="
