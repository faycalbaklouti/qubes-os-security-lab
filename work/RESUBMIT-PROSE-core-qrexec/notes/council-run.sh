#!/bin/sh
set -u
round=$1; kind=$2; art=$3; shift 3
ctx=""
for c in "$@"; do ctx="$ctx --context $c"; done
log=/tmp/rpcq263/round-$round.log
python3 /srv/lanes/council.py --item RESUBMIT-PROSE-core-qrexec-263 --round "$round" --kind "$kind" --repo QubesOS/qubes-core-qrexec --author anthropic/claude-fable-5-2 $ctx "$art" > "$log" 2>&1
echo "COUNCIL_EXIT=$?" >> "$log"
