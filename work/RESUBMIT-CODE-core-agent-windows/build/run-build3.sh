#!/usr/bin/env bash
# Builds the round-3 trees (variants3.tgz) in the build VM; deps from the first run are reused.
set -uo pipefail
L=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-agent-windows
KEY=$L/buildvm/win-build.key
SSH=(ssh -i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o BatchMode=yes -o LogLevel=ERROR -p 22449 user@127.0.0.1)
SCP=(scp -i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o BatchMode=yes -o LogLevel=ERROR -P 22449)
cd $L/build || exit 1
echo "WORKING: RESUBMIT-CODE-core-agent-windows - EWDK builds round 3 $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
sha256sum variants3.tgz rc-build.ps1
"${SCP[@]}" variants3.tgz user@127.0.0.1:C:/rc/
"${SSH[@]}" 'powershell -ExecutionPolicy Bypass -Command "if (Test-Path C:\rc\src) { Remove-Item -Recurse -Force C:\rc\src }; New-Item -ItemType Directory -Force C:\rc\src | Out-Null; cd C:\rc\src; tar -xzf C:\rc\variants3.tgz; (Get-ChildItem C:\rc\src).Name; Remove-Item -Recurse -Force C:\rc\out -ErrorAction SilentlyContinue"' | tr -d '\r'
run() { echo "=== $(date -u +%FT%TZ) $*"; "${SSH[@]}" "powershell -ExecutionPolicy Bypass -File C:\\rc\\rc-build.ps1 $*" | tr -d '\r'; }
for v in "variant base Release" "variant pr20r3 Release" "variant pr20r3 Debug" "variant pr21r3c1 Release" "variant pr21r3c2 Release" "variant pr21r3 Release" "variant pr21r3 Debug"; do run $v; done
"${SSH[@]}" 'powershell -ExecutionPolicy Bypass -Command "Compress-Archive -Path C:\rc\out\*, C:\rc\logs\agent-pr2*r3*, C:\rc\logs\agent-base* -DestinationPath C:\rc\rc-built3.zip -Force; (Get-Item C:\rc\rc-built3.zip).Length"' | tr -d '\r'
"${SCP[@]}" user@127.0.0.1:C:/rc/rc-built3.zip $L/build/rc-built3.zip
ls -l $L/build/rc-built3.zip
echo "RC_PIPELINE_COMPLETE $(date -u +%FT%TZ)"
