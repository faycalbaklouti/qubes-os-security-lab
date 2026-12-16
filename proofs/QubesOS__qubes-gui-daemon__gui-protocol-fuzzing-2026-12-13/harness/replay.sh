#!/bin/bash
# gui-fuzz: replay one input in a fresh X server.  usage: replay.sh <tag> <variant> <file> [faithful] [trace]
TAG=$1; VAR=$2; F=$3; ID=replay-$$
. /work/harness/worker-common.sh
set_variant $VAR
export U22_BUILD=$TAG
[ "$4" = faithful ] && export U22_FAITHFUL=1
[ "$5" = trace ] && export U22_TRACE=1
[ -n "$U22_WM_ON" ] && export U22_WM=1
start_x
timeout 120 /work/build/$TAG/guid_fuzz -detect_leaks=0 -timeout=60 "$F" 2>&1
echo "replay rc=$? tag=$TAG variant=$VAR faithful=${U22_FAITHFUL:-0}"
stop_x
