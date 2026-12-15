#!/bin/bash
# Council plan rounds (round 1) for the five gui-daemon PRs of lane RESUBMIT-CODE-gui-daemon-w2a.
# Usage: council-plan.sh <round> <pr>...   (default: round 1, all five)
LD=/srv/lanes/RESUBMIT-CODE-gui-daemon-w2a/lane
round=${1:-1}; shift || true
prs=${*:-190 191 195 196 197}
mkdir -p "$LD/council-logs"
for n in $prs; do
  (
    extra=()
    [ -f "$LD/PR-$n/round-$round-context.md" ] && extra=(--context "$LD/PR-$n/round-$round-context.md")
    python3 /srv/lanes/council.py --item "RESUBMIT-gui-daemon-w2a-$n" --round "$round" --kind plan \
      --repo QubesOS/qubes-gui-daemon --author anthropic/claude-opus-5-5 \
      --context "$LD/PR-$n/context-main.txt" --context "$LD/PR-$n/DECISION.md" "${extra[@]}" \
      "$LD/PR-$n/PLAN.md" > "$LD/council-logs/plan-r$round-$n.log" 2>&1
    echo "DONE plan r$round $n rc=$? $(date -u +%H:%M:%S)" >> "$LD/council-logs/status.log"
  ) &
done
wait
echo "ALLDONE plan r$round $(date -u +%H:%M:%S)" >> "$LD/council-logs/status.log"
