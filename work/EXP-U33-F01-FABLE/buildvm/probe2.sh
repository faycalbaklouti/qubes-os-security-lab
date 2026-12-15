#!/usr/bin/env bash
LD=/srv/qubes-lab/runs/completion-20261212/EXP-U33-F01-FABLE
SSH_OPTS=(-i "$LD/buildvm/win-build.key" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o BatchMode=yes -o LogLevel=ERROR -o ConnectTimeout=8 -p 22436)
echo "--- ver"
timeout 30 ssh "${SSH_OPTS[@]}" user@127.0.0.1 'ver' 2>&1 | tr -d '\r'
echo "rc=$?"
echo "--- drives and dirs"
timeout 60 ssh "${SSH_OPTS[@]}" user@127.0.0.1 'powershell -NoProfile -Command "Get-PSDrive -PSProvider FileSystem | Format-Table Name,Used,Free,Description -AutoSize; Get-ChildItem C:\ | Select-Object Name; if (Test-Path C:\b) { Get-ChildItem C:\b | Select-Object Name,Length }; (Get-CimInstance Win32_OperatingSystem).Version; whoami /groups | findstr /i admin"' 2>&1 | tr -d '\r'
echo "rc=$?"
