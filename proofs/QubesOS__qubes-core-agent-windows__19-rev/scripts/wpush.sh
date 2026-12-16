#!/usr/bin/env bash
# usage: wpush.sh <local file> <windows path>: copy a file into the Windows qube through qrexec stdin (as SYSTEM)
set -uo pipefail
VM=${WIN_QUBE:-e2e-rv3w-win}
enc() { printf '%s' "$1" | iconv -f UTF-8 -t UTF-16LE | base64 -w0; }
qvm-run -u SYSTEM --pass-io "$VM" "powershell -NoProfile -NonInteractive -EncodedCommand $(enc "\$p='$2'; New-Item -ItemType Directory -Force (Split-Path \$p) | Out-Null; \$s=[Console]::OpenStandardInput(); \$f=[IO.File]::Create(\$p); \$s.CopyTo(\$f); \$f.Close(); (Get-FileHash \$p).Hash.ToLower() + '  ' + \$p")" < "$1" 2>&1 | tr -d '\r'
