#!/usr/bin/env bash
# Runs on the lab host: sends the sources to the EWDK build VM and builds windows-utils#11, the agent at main and the #19 branch.
set -uo pipefail
A=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-agent-windows/build19
KEY=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-agent-windows/buildvm/win-build.key
SSH=(ssh -i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o BatchMode=yes -o LogLevel=ERROR -o ConnectTimeout=30 -p 22449 user@127.0.0.1)
SCP=(scp -i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o BatchMode=yes -o LogLevel=ERROR -P 22449)
cd "$A" || exit 1
echo "WORKING: RESUBMIT-V3-core-agent-windows - EWDK builds $(date -u +%FT%TZ)"
sha256sum src.tgz rv3-build.ps1
"${SSH[@]}" 'powershell -ExecutionPolicy Bypass -Command "New-Item -ItemType Directory -Force C:\rv3 | Out-Null; if (Test-Path C:\rv3\src) { Remove-Item -Recurse -Force C:\rv3\src }; if (Test-Path C:\rv3\out) { Remove-Item -Recurse -Force C:\rv3\out }; if (Test-Path C:\rv3\logs) { Remove-Item -Recurse -Force C:\rv3\logs }"'
"${SCP[@]}" src.tgz rv3-build.ps1 user@127.0.0.1:C:/rv3/
"${SSH[@]}" 'powershell -ExecutionPolicy Bypass -Command "New-Item -ItemType Directory -Force C:\rv3\src | Out-Null; cd C:\rv3\src; tar -xzf C:\rv3\src.tgz; Get-ChildItem C:\rv3\src -Directory | ForEach-Object { $_.Name }"' | tr -d '\r'
run() { echo "=== $(date -u +%FT%TZ) $*"; "${SSH[@]}" "powershell -ExecutionPolicy Bypass -File C:\\rv3\\rv3-build.ps1 $*" | tr -d '\r'; }
run prep
run wu
run agent main Release
run agent pr19 Release
run agent pr19 Debug
"${SSH[@]}" 'powershell -ExecutionPolicy Bypass -Command "Compress-Archive -Path C:\rv3\out\*, C:\rv3\logs\* -DestinationPath C:\rv3\built.zip -Force; (Get-Item C:\rv3\built.zip).Length"' | tr -d '\r'
"${SCP[@]}" user@127.0.0.1:C:/rv3/built.zip "$A/built.zip"
ls -l "$A/built.zip"
echo "RV3_PIPELINE_COMPLETE $(date -u +%FT%TZ)"
