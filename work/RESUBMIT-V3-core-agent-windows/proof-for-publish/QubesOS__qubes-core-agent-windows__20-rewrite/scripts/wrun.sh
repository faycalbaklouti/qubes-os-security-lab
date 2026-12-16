#!/usr/bin/env bash
# usage: wrun.sh <SYSTEM|user> <local .ps1> [args...]: copy a PowerShell script into C:\rcaw of e2e-rcaw-win and run it there
set -uo pipefail
VM=${WIN_QUBE:-e2e-rcaw-win}
WHO=$1; PS=$2; shift 2
U=(); [ "$WHO" = SYSTEM ] && U=(-u SYSTEM)
enc() { printf '%s' "$1" | iconv -f UTF-8 -t UTF-16LE | base64 -w0; }
N=$(basename "$PS")
qvm-run -u SYSTEM --pass-io "$VM" "powershell -NoProfile -NonInteractive -EncodedCommand $(enc "New-Item -ItemType Directory -Force C:\\rcaw | Out-Null; \$s=[Console]::OpenStandardInput(); \$f=[IO.File]::Create('C:\\rcaw\\$N'); \$s.CopyTo(\$f); \$f.Close()")" < "$PS" >/dev/null 2>&1
qvm-run "${U[@]}" -p "$VM" "powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -OutputFormat Text -File C:\\rcaw\\$N $*" 2>&1 < /dev/null | tr -d '\r'
