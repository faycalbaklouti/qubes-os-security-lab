#!/usr/bin/env bash
set -euo pipefail
LD=/srv/qubes-lab/runs/completion-20261212/EXP-U33-F01-FABLE
KEY="$LD/buildvm/win-build.key"
SSH_OPTS=(-i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o BatchMode=yes -o LogLevel=ERROR -p 22436)
SCP_OPTS=(-i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o BatchMode=yes -o LogLevel=ERROR -P 22436)
W=user@127.0.0.1
cd "$LD/build"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
if [ "${1:-all}" = "all" ] || [ "${1:-}" = "stage" ]; then
  tar -czf qwt.tgz -C qwt .
  tar -czf xenvbd-src.tgz -C qwt/vmm-xen-windows-pvdrivers xenvbd
  tar -czf variants.tgz variants
  ssh "${SSH_OPTS[@]}" $W 'cmd /c "mkdir C:\b\qwt 2>nul & exit /b 0"'
  scp "${SCP_OPTS[@]}" qwt.tgz xenvbd-src.tgz variants.tgz f01-build.ps1 $W:C:/b/
  ssh "${SSH_OPTS[@]}" $W 'powershell -ExecutionPolicy Bypass -Command "cd C:\b\qwt; tar -xzf C:\b\qwt.tgz; cd C:\b; if (Test-Path C:\b\variants) { Remove-Item -Recurse -Force C:\b\variants }; tar -xzf C:\b\variants.tgz; (Get-ChildItem C:\b\qwt, C:\b\variants).FullName; (Get-CimInstance Win32_OperatingSystem).Version"'
fi
[ "${1:-all}" = "stage" ] && exit 0
n=300
for v in base ref ab b; do
  echo "=== $(date -u +%FT%TZ) variant $v build number $n"
  ssh "${SSH_OPTS[@]}" $W "powershell -ExecutionPolicy Bypass -File C:\\b\\f01-build.ps1 -Variant $v -BuildNumber $n" | tr -d '\r'
  n=$((n + 1))
done
ssh "${SSH_OPTS[@]}" $W 'powershell -ExecutionPolicy Bypass -Command "Compress-Archive -Path C:\b\out\* -DestinationPath C:\b\f01-built.zip -Force; (Get-Item C:\b\f01-built.zip).Length"'
scp "${SCP_OPTS[@]}" $W:C:/b/f01-built.zip "$LD/build/f01-built.zip"
ls -l "$LD/build/f01-built.zip"
echo "F01_PIPELINE_COMPLETE $(date -u +%FT%TZ)"
