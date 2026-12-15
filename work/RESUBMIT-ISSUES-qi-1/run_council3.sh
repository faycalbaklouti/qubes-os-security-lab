#!/bin/bash
# Copy of run_council2.sh, which must not be edited while rounds still run from it.
set -u
n="$1"; round="$2"; author="$3"
cd /srv/lanes/RESUBMIT-ISSUES-qi-1 || exit 1
d="ISSUE-qubes-issues-$n"
case "$n" in
  11318) pr=work/pr-QubesOS__qubes-core-admin__1000.txt ;;
  11319) pr=work/pr-QubesOS__qubes-core-admin__999.txt ;;
  11320) pr=work/pr-QubesOS__qubes-core-agent-linux__705.txt ;;
  11321) pr=work/pr-QubesOS__qubes-core-agent-linux__704.txt ;;
  11325) pr=live/qubes-vmm-xen__227__comments.json ;;
  11330) pr=work/pr-QubesOS__qubes-gui-daemon__191.txt ;;
  11331) pr=work/pr-QubesOS__qubes-core-qrexec__256.txt ;;
  11348) pr=live/qubes-core-admin__1005__pr.json ;;
  *) echo "unknown issue $n"; exit 1 ;;
esac
extra=()
for r in $(seq 1 $((round - 1))); do
  [ -f "/srv/lanes/council/RESUBMIT-ISSUES-qi-1-$n/round-$r/RESPONSES.md" ] && extra+=(--context "/srv/lanes/council/RESUBMIT-ISSUES-qi-1-$n/round-$r/RESPONSES.md")
done
if [ -f "$d/extra-context.txt" ]; then
  while IFS= read -r f; do [ -n "$f" ] && extra+=(--context "$f"); done < "$d/extra-context.txt"
fi
q="This is an in-place rewrite of the body of one of our own open issues on QubesOS/qubes-issues, to the rules adopted on 14 Dec 2026 (skill qubes-description-quality, D3 and D4). The title and its kind tag stay as they are (title.current.txt): the brief allows a title change only where the kind tag changed, and it did not. The issue as it is now, with every comment, is in the snapshot JSON; the linked fix PR (or the closed PR thread) is given too. Check every fact in the new body against those files and the linked trace, say what a maintainer would miss or want dropped, and check that no sentence a person quoted in a comment was changed. The review list in the Models used line names the earlier reviewers from our attribution record plus this council's critics. The RESPONSES.md files of the earlier rounds say what was decided and why; a point settled there needs new evidence to be raised again."
if [ -f "$d/council-note.txt" ]; then
  q="$q $(cat "$d/council-note.txt")"
fi
if [ "$round" -eq 5 ]; then
  q="$q This is the arbiter round of the council skill: rounds 1 to 4 did not end clean. Judge the current text. For any point still open between the author and an earlier critic, say which side the QubesOS maintainers would take and give the evidence. Raise a new blocking point only for a factual error, a claim beyond the evidence, or a broken rule in the current text."
fi
if [ -f "$d/round-$round-note.txt" ]; then
  q="$q $(cat "$d/round-$round-note.txt")"
fi
python3 /srv/lanes/council.py --item "RESUBMIT-ISSUES-qi-1-$n" --round "$round" --kind prose --repo QubesOS/qubes-issues \
  --author "$author" --question "$q" \
  --context "$d/PLAN.md" --context "$d/title.current.txt" --context "snap2/QubesOS__qubes-issues__$n.json" --context "$pr" "${extra[@]}" \
  "$d/body.md" > "$d/council-round-$round.out" 2>&1
rc=$?
echo "$(date -u +%T) DONE issue=$n round=$round rc=$rc $(grep -E '^COUNCIL-RESULT' "$d/council-round-$round.out" | cut -c1-140)" >> council-events.log
