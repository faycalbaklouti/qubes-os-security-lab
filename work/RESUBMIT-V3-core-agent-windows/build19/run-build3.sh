#!/usr/bin/env bash
# Runs on the lab host: builds the #19 tree of commit 1ee326f7 (pr19c) in Release and Debug, against the windows-utils#11 artifacts of run-build.sh
set -uo pipefail
A=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-agent-windows/build19
KEY=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-agent-windows/buildvm/win-build.key
SSH=(ssh -i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o BatchMode=yes -o LogLevel=ERROR -o ConnectTimeout=30 -p 22449 user@127.0.0.1)
SCP=(scp -i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o BatchMode=yes -o LogLevel=ERROR -P 22449)
cd "$A" || exit 1
echo "WORKING: RESUBMIT-V3-core-agent-windows - EWDK builds of pr19c $(date -u +%FT%TZ)"
sha256sum src3.tgz rv3-build.ps1
"${SCP[@]}" src3.tgz rv3-build.ps1 user@127.0.0.1:C:/rv3/
"${SSH[@]}" 'powershell -ExecutionPolicy Bypass -Command "cd C:\rv3\src; if (Test-Path pr19c) { Remove-Item -Recurse -Force pr19c }; tar -xzf C:\rv3\src3.tgz; Get-ChildItem C:\rv3\src -Directory | ForEach-Object { $_.Name }"' | tr -d '\r'
run() { echo "=== $(date -u +%FT%TZ) $*"; "${SSH[@]}" "powershell -ExecutionPolicy Bypass -File C:\\rv3\\rv3-build.ps1 $*" | tr -d '\r'; }
run agent pr19c Release
run agent pr19c Debug
"${SSH[@]}" 'powershell -ExecutionPolicy Bypass -Command "Compress-Archive -Path C:\rv3\out\pr19c-Release, C:\rv3\out\pr19c-Debug, C:\rv3\logs\agent-pr19c-* -DestinationPath C:\rv3\built3.zip -Force; (Get-Item C:\rv3\built3.zip).Length"' | tr -d '\r'
"${SCP[@]}" user@127.0.0.1:C:/rv3/built3.zip "$A/built3.zip"
ls -l "$A/built3.zip"
echo "RV3_PIPELINE_COMPLETE $(date -u +%FT%TZ)"
