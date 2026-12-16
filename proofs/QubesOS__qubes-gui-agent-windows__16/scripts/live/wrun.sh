#!/usr/bin/env bash
# usage: wrun.sh <SYSTEM|user> <local .ps1> [args...]: copy a PowerShell script into C:\rv3w of the Windows qube and run it there
set -uo pipefail
VM=${WIN_QUBE:-win11-test}
WHO=$1; PS=$2; shift 2
U=(-u "$WHO")
enc() { printf '%s' "$1" | iconv -f UTF-8 -t UTF-16LE | base64 -w0; }
N=$(basename "$PS")
qvm-run -u SYSTEM --pass-io "$VM" "powershell -NoProfile -NonInteractive -EncodedCommand $(enc "New-Item -ItemType Directory -Force C:\\rv3gaw2 | Out-Null; \$s=[Console]::OpenStandardInput(); \$f=[IO.File]::Create('C:\\rv3gaw2\\$N'); \$s.CopyTo(\$f); \$f.Close()")" < "$PS" >/dev/null 2>&1
qvm-run "${U[@]}" -p "$VM" "powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -OutputFormat Text -File C:\\rv3gaw2\\$N $*" 2>&1 < /dev/null | tr -d '\r'
