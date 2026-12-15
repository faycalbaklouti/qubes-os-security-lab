#!/usr/bin/env bash
# Driver on the lab host: stage sources into the build VM (ssh 127.0.0.1:22449) and run rc-build.ps1 steps.
set -uo pipefail
L=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-agent-windows
KEY=$L/buildvm/win-build.key
SSH=(ssh -i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o BatchMode=yes -o LogLevel=ERROR -p 22449 user@127.0.0.1)
SCP=(scp -i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o BatchMode=yes -o LogLevel=ERROR -P 22449)
cd $L/build || exit 1
echo "WORKING: RESUBMIT-CODE-core-agent-windows - EWDK builds $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
if [ ! -f qwt-src.tgz ]; then
  tar -czf qwt-src.tgz --exclude=.git -C /srv/qubes-lab/runs/completion-20261212/L7-e2e-windows/src/qwt builderv2 core-vchan-xen windows-utils core-qubesdb core-agent-windows
fi
sha256sum qwt-src.tgz variants.tgz rc-build.ps1
"${SSH[@]}" 'cmd /c "mkdir C:\rc 2>nul & mkdir C:\rc\qwt 2>nul & exit /b 0"'
"${SCP[@]}" qwt-src.tgz variants.tgz rc-build.ps1 user@127.0.0.1:C:/rc/
"${SSH[@]}" 'powershell -ExecutionPolicy Bypass -Command "cd C:\rc\qwt; if (-not (Test-Path C:\rc\qwt\builderv2)) { tar -xzf C:\rc\qwt-src.tgz }; if (Test-Path C:\rc\src) { Remove-Item -Recurse -Force C:\rc\src }; New-Item -ItemType Directory -Force C:\rc\src | Out-Null; cd C:\rc\src; tar -xzf C:\rc\variants.tgz; (Get-ChildItem C:\rc\qwt, C:\rc\src).FullName; (Get-CimInstance Win32_OperatingSystem).Version"' | tr -d '\r'
run() { echo "=== $(date -u +%FT%TZ) $*"; "${SSH[@]}" "powershell -ExecutionPolicy Bypass -File C:\\rc\\rc-build.ps1 $*" | tr -d '\r'; }
[ -f deps.done ] || { run deps && touch deps.done; }
for v in "variant base Release" "variant pr20 Release" "variant pr21c2 Release" "variant pr21 Release" "variant pr21 Debug"; do run $v; done
"${SSH[@]}" 'powershell -ExecutionPolicy Bypass -Command "Compress-Archive -Path C:\rc\out\*, C:\rc\logs\* -DestinationPath C:\rc\rc-built.zip -Force; (Get-Item C:\rc\rc-built.zip).Length"' | tr -d '\r'
"${SCP[@]}" user@127.0.0.1:C:/rc/rc-built.zip $L/build/rc-built.zip
ls -l $L/build/rc-built.zip
echo "RC_PIPELINE_COMPLETE $(date -u +%FT%TZ)"
