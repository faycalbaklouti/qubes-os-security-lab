#!/usr/bin/env bash
set -euo pipefail
U33=/srv/qubes-lab/runs/completion-20261212/EXP-U33
KEY="$U33/buildvm/win-build.key"
SSH_OPTS=(-i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -p 22433)
SCP_OPTS=(-i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -P 22433)

ssh "${SSH_OPTS[@]}" <email> 'cmd /c "mkdir C:\b\qwt 2>nul & exit /b 0"'
scp "${SCP_OPTS[@]}" "$U33/qwt-patched.tgz" "$U33/u33-build.ps1" <email>:C:/b/
ssh "${SSH_OPTS[@]}" <email> 'powershell -ExecutionPolicy Bypass -Command "cd C:\b\qwt; tar -xzf C:\b\qwt-patched.tgz; ls"'
ssh "${SSH_OPTS[@]}" <email> 'powershell -ExecutionPolicy Bypass -File C:\b\u33-build.ps1'
scp "${SCP_OPTS[@]}" <email>:C:/b/u33-built.zip "$U33/u33-built.zip"
ls -lh "$U33/u33-built.zip"
echo "EWDK_PIPELINE_COMPLETE"
