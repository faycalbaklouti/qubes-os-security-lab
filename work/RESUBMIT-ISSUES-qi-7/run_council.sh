#!/bin/bash
set -u
n="$1"; round="$2"
cd /srv/lanes/RESUBMIT-ISSUES-qi-7 || exit 1
d="ISSUE-qubes-issues-$n"
item="RESUBMIT-ISSUES-qi-7-$n"
out="$d/council-round-$round.out"
context=(--context CONTEXT-ALL.md --context "$d/title.current.txt" --context "dump/$n.md" --context "$d/EVIDENCE.txt" --context "$d/style-check.round-$round.txt")
case "$n" in
  11401) context+=(--context verify/raw/11401/README.md --context scratch-11401/time-p.log) ;;
  11402) context+=(--context verify/raw/11401/README.md --context run-11402/run-11402.raw.log) ;;
  *) context+=(--context "verify/raw/$n/README.md") ;;
esac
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
echo "$(date -u +%T) START issue=$n round=$round" >> council-events.log
python3 /srv/lanes/council.py --item "$item" --round "$round" --kind prose --repo QubesOS/qubes-issues \
  --author anthropic/claude-fable-5-2 --question "$question" "${context[@]}" "${artifacts[@]}" > "$out" 2>&1
rc=$?
echo "$(date -u +%T) DONE issue=$n round=$round rc=$rc $(grep -E '^COUNCIL-RESULT' "$out" | cut -c1-160)" >> council-events.log
