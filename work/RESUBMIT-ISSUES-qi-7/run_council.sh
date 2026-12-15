#!/bin/bash
# Runs from /srv/lanes/council, not the lane dir: lane_stop.sh stops processes by that cwd,
# and a lane restart would otherwise kill a round that is still waiting for critic slots.
set -u
n="$1"; round="$2"
L=/srv/lanes/RESUBMIT-ISSUES-qi-7
cd /srv/lanes/council || exit 1
d="$L/ISSUE-qubes-issues-$n"
item="RESUBMIT-ISSUES-qi-7-$n"
author="${AUTHOR:-anthropic/claude-opus-5-5}"
out="$d/council-round-$round.out"
context=(--context "$L/CONTEXT-ALL.md" --context "$d/title.current.txt" --context "$L/dump/$n.md" --context "$d/style-check.round-$round.txt")
if [ -f "$d/context-round-$round.txt" ]; then
  while IFS= read -r f; do [ -n "$f" ] && context+=(--context "$f"); done < "$d/context-round-$round.txt"
fi
for r in $(seq 1 $((round - 1))); do
  f="/srv/lanes/council/$item/round-$r/RESPONSES.md"
  if [ -f "$f" ]; then
    cp "$f" "$d/RESPONSES-round-$r.md"
    context+=(--context "$d/RESPONSES-round-$r.md")
  fi
done
if [ "$round" = 1 ]; then
  artifacts=("$d/PLAN.md" "$d/body.md")
else
  artifacts=("$d/body.md")
  context+=(--context "$d/PLAN.md")
fi
question="$(cat "$d/question-round-$round.txt")"
echo "$(date -u +%T) START issue=$n round=$round author=$author" >> "$L/council-events.log"
python3 /srv/lanes/council.py --item "$item" --round "$round" --kind prose --repo QubesOS/qubes-issues \
  --author "$author" --question "$question" "${context[@]}" "${artifacts[@]}" > "$out" 2>&1
rc=$?
echo "$(date -u +%T) DONE issue=$n round=$round rc=$rc $(grep -E '^COUNCIL-RESULT' "$out" | cut -c1-160)" >> "$L/council-events.log"
