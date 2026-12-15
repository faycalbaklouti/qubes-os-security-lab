#!/bin/bash
# usage: run_council2.sh <issue number> <round>   (run on aws2; rounds 2 and later, author Claude Opus 5.5)
set -u
n="$1"; round="$2"
cd /srv/lanes/RESUBMIT-ISSUES-qi-3/work || exit 1
d="ISSUE-qubes-issues-$n"
extra=()
for f in "$d"/ctx/*; do extra+=(--context "$f"); done
for r in $(seq 1 $((round - 1))); do
  src="/srv/lanes/council/RESUBMIT-ISSUES-qi-3-$n/round-$r/RESPONSES.md"
  [ -f "$src" ] && cp "$src" "$d/RESPONSES-round-$r.md" && extra+=(--context "$d/RESPONSES-round-$r.md")
done
[ -f "$d/CHANGES-since-round-1.md" ] && extra+=(--context "$d/CHANGES-since-round-1.md")
q="This is an in-place rewrite of the body of one of our own open issues on QubesOS/qubes-issues, to the rules adopted on 14 Dec 2026 (skill qubes-description-quality, D0, D3, D4 and D6). Earlier rounds were answered in RESPONSES-round-<n>.md, and CHANGES-since-round-1.md says what changed after round 1 and why. The title is not part of this edit: the lane brief allows a title change only where the kind tag changed, the kind-tag changes of #11363, #11364 and #11372 are live since 14 Dec 21:05 UTC, and title.current.txt holds the live title, so don't judge the title. The issue as it is now, with every comment, is in issue-$n-current-thread.txt (GitHub snapshot of 15 Dec 11:00 UTC). The linked fix PR with its reviews and comments, the proof README and the raw run logs and scripts are given as context. Check every fact in the new body against those files, say what a maintainer would miss or want dropped, and check that no sentence a person quoted in a comment was changed. A fold holds an excerpt of a raw log with the substitutions and cuts that the text declares. PROOF_URL, where it occurs, is a placeholder that the publisher replaces with the tracker permalink of the proof folder whose README is given as context. The Models used line follows the lane brief: earlier steps come from the attribution record, with unknown where it names no model (the word every one of our issues and PRs uses); the title entry names who wrote the live title; the review entry names the critics whose reviews returned in this council, by the model that actually answered."
python3 /srv/lanes/council.py --item "RESUBMIT-ISSUES-qi-3-$n" --round "$round" --kind prose --repo QubesOS/qubes-issues \
  --author anthropic/claude-opus-5-5 --question "$q" \
  --context "$d/PLAN.md" --context "$d/title.current.txt" "${extra[@]}" \
  "$d/body.md" > "$d/council-round-$round.out" 2>&1
rc=$?
echo "$(date -u +%T) DONE issue=$n round=$round rc=$rc $(grep -E '^COUNCIL-RESULT' "$d/council-round-$round.out" | cut -c1-160)" >> council-events.log
