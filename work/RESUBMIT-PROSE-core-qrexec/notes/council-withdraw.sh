#!/bin/sh
set -u
round=$1
ITEM=RESUBMIT-PROSE-core-qrexec-263
dir=/srv/lanes/council/$ITEM/round-$round
if ls "$dir" 2>/dev/null | grep -q -E '^(work-|openai|ai-gateway|anthropic)'; then
  echo "round $round has critics at work or answers; not withdrawn"
  exit 1
fi
for p in $(pgrep -f "council-run.sh $round "); do
  c=$(tr '\0' ' ' < /proc/$p/cmdline 2>/dev/null)
  case "$c" in "sh /tmp/rpcq263/council-run.sh $round "*) kill "$p" && echo "stopped wrapper $p" ;; esac
done
for p in $(pgrep -f "council.py --item $ITEM --round $round "); do
  c=$(tr '\0' ' ' < /proc/$p/cmdline 2>/dev/null)
  case "$c" in "python3 /srv/lanes/council.py --item $ITEM --round $round "*) kill "$p" && echo "stopped council $p" ;; esac
done
sleep 2
if ls "$dir" 2>/dev/null | grep -q -E '^(work-|openai|ai-gateway|anthropic)'; then
  echo "a critic started meanwhile; folder kept"
  exit 1
fi
rm -rf "$dir" "/tmp/rpcq263/round-$round.log"
echo "round $round withdrawn before any critic started"
