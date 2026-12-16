#!/usr/bin/env bash
# usage: push-variant.sh <variant>: copy build/<variant>/qrexec-agent.exe and windows-utils.dll into C:\rv3w\build\<variant>\ of the Windows qube
set -uo pipefail
D=/root/e2e/RV3W
V=$1
qvm-run -u SYSTEM -p e2e-rv3w-win "cmd /c del /q \"C:\\rv3w\\build\\$V\$f\" 2>nul & echo removed-stray" < /dev/null 2>&1 | tr -d '\r' | grep removed-stray
for f in qrexec-agent.exe windows-utils.dll; do
  bash $D/wpush.sh "$D/build/$V/$f" "C:\\rv3w\\build\\$V\\$f" | grep -E '^[0-9a-f]{64}'
done
