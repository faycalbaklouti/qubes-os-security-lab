#!/bin/bash
# usage: run_council.sh <issue number> <round>   (run on aws2 in the lane's work dir)
set -u
n="$1"; round="$2"
cd /srv/lanes/RESUBMIT-ISSUES-qi-3/work || exit 1
d="ISSUE-qubes-issues-$n"
if [ -f "$d/title.txt" ]; then tfile="$d/title.txt"; tnote="The new title is in title.txt: its kind tag changed, and its wording was settled by the cross-family kind review and that review's own council, so it is not up for change here."; else tfile="$d/title.current.txt"; tnote="The title stays as it is (title.current.txt): the brief allows a title change only where the kind tag changed, and it did not."; fi
extra=()
for f in "$d"/ctx/*; do extra+=(--context "$f"); done
for r in $(seq 1 $((round - 1))); do
  [ -f "/srv/lanes/council/RESUBMIT-ISSUES-qi-3-$n/round-$r/RESPONSES.md" ] && cp "/srv/lanes/council/RESUBMIT-ISSUES-qi-3-$n/round-$r/RESPONSES.md" "$d/RESPONSES-round-$r.md" && extra+=(--context "$d/RESPONSES-round-$r.md")
done
q="This is an in-place rewrite of the body of one of our own open issues on QubesOS/qubes-issues, to the rules adopted on 14 Dec 2026 (skill qubes-description-quality, D0, D3, D4 and D6). $tnote The issue as it is now, with every comment, is in issue-$n-current-thread.txt. The linked fix PR with its reviews and comments, the proof README and the raw run logs and scripts are given as context. Check every fact in the new body against those files, say what a maintainer would miss or want dropped, check that no sentence a person quoted in a comment was changed, and say which option of PLAN.md the maintainers would choose. The fold holds an excerpt of the raw log with the substitutions that the text declares. PROOF_URL, where it occurs, is a placeholder that the publisher replaces with the permalink of the new proof folder (new-proof-README.md, new-proof-run.log). The review part of the Models used line names this council's critics. It is corrected to the critics whose reviews return before the text is queued."
python3 /srv/lanes/council.py --item "RESUBMIT-ISSUES-qi-3-$n" --round "$round" --kind prose --repo QubesOS/qubes-issues \
  --author anthropic/claude-fable-5-2 --question "$q" \
  --context "$d/PLAN.md" --context "$tfile" "${extra[@]}" \
  "$d/body.md" > "$d/council-round-$round.out" 2>&1
rc=$?
echo "$(date -u +%T) DONE issue=$n round=$round rc=$rc $(grep -E '^COUNCIL-RESULT' "$d/council-round-$round.out" | cut -c1-160)" >> council-events.log
