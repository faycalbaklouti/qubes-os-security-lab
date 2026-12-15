#!/bin/bash
set -u
NAME=${1:?usage: run_bg.sh <name> <command...>}
shift
cd /srv/e2e/u53
setsid nohup bash -c "$*; echo \"BG_EXIT rc=\$?\"" > "bg-$NAME.log" 2>&1 < /dev/null &
echo $! > "bg-$NAME.pid"
echo "BG_STARTED $NAME pid=$(cat "bg-$NAME.pid")"
