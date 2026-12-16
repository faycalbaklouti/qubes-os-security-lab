#!/usr/bin/env bash
# Runs on the lab host: EWDK Release builds of gui-agent-windows master (tree 3b6ae519) and PR #16 (tree 28c40f81)
set -uo pipefail
A=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-gui-agent-windows-2/build
KEY=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-agent-windows/buildvm/win-build.key
SSH=(ssh -i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o BatchMode=yes -o LogLevel=ERROR -o ConnectTimeout=30 -p 22449 user@127.0.0.1)
SCP=(scp -i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o BatchMode=yes -o LogLevel=ERROR -P 22449)
cd "$A" || exit 1
echo "WORKING: RESUBMIT-V3-gui-agent-windows-2 - EWDK builds $(date -u +%FT%TZ)"
sha256sum src.tgz rv3gaw2-build.ps1
"${SSH[@]}" 'powershell -Command "New-Item -ItemType Directory -Force C:\rv3gaw2 | Out-Null"' >/dev/null
"${SCP[@]}" src.tgz rv3gaw2-build.ps1 user@127.0.0.1:C:/rv3gaw2/
"${SSH[@]}" 'powershell -ExecutionPolicy Bypass -Command "cd C:\rv3gaw2; if (Test-Path src) { Remove-Item -Recurse -Force src }; New-Item -ItemType Directory src | Out-Null; cd src; tar -xzf C:\rv3gaw2\src.tgz; Get-ChildItem -Directory | ForEach-Object { $_.Name }"' | tr -d '\r'
for n in master pr16; do echo "=== $(date -u +%FT%TZ) build $n"; "${SSH[@]}" "powershell -ExecutionPolicy Bypass -File C:\\rv3gaw2\\rv3gaw2-build.ps1 $n" | tr -d '\r'; done
"${SSH[@]}" 'powershell -ExecutionPolicy Bypass -Command "Compress-Archive -Path C:\rv3gaw2\out\*, C:\rv3gaw2\logs\* -DestinationPath C:\rv3gaw2\built.zip -Force; (Get-Item C:\rv3gaw2\built.zip).Length"' | tr -d '\r'
"${SCP[@]}" user@127.0.0.1:C:/rv3gaw2/built.zip "$A/built.zip"
ls -l "$A/built.zip"
echo "RV3GAW2_PIPELINE_COMPLETE $(date -u +%FT%TZ)"
