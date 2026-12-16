#!/bin/bash
set -u
L=.
cd "$L" || exit 1
for pid in "$@"; do kill "$pid" 2>/dev/null && echo "killed waiting client pid $pid"; done
qvm-kill openbsd-8 2>&1; sleep 3
[ -f drop2-template-checks.log ] && mv drop2-template-checks.log drop2-start-3600s.log
qvm-prefs openbsd-8 debug True
echo "debug=$(qvm-prefs openbsd-8 debug)"
nohup qvm-start openbsd-8 > qvm-start-debug.log 2>&1 < /dev/null &
sleep 2
xl list | grep openbsd
date -u
