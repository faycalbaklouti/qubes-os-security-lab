#!/bin/bash
set -u
n="$1"; round="$2"; author="${3:-anthropic/claude-opus-5-5}"
cd /srv/lanes/RESUBMIT-ISSUES-qi-5/out || exit 1
d="ISSUE-qubes-issues-$n"
item="RESUBMIT-ISSUES-qi-5-$n"
if [ -f "$d/title.txt" ]; then
  tnote="The title changes with the kind tag, from title.current.txt to title.txt, as the cross-family kind review confirmed (kind-review file); I kept that review's title word for word."
elif [ -f "$d/ctx/title-note-$n.txt" ]; then
  tnote="A judge already applied the kind review's new title (and the same tag on the fix PR) on 14 Dec 2026 at 21:05 UTC, with one inserted paragraph that this body replaces (title-note file); this edit keeps that title and replaces the whole body."
else
  tnote="The title stays as it is (title.current.txt): the brief for this rewrite allows a new title only where the kind tag changed, and it did not. Where the title is Gemini's wording, a rewritten title is proposed to the orchestrator separately (title.proposed.txt, context only); it is not part of this edit. title-history.json lists every rename of the title."
fi
q="This is an in-place rewrite of the body of one of our own open issues on QubesOS/qubes-issues, to the rules adopted on 14 Dec 2026 (skill qubes-description-quality: D0, D3, D4, D6). PLAN.md holds the options; RESPONSES-round-*.md answer every point of the earlier rounds and record the choice made (one fold with the observed trace, because the user's rule 6a asks an issue that claims a live result to carry its trace in a fold). Judge that choice too, and name in CHOICE the option the maintainers would prefer. $tnote The issue as it was before this rewrite is in the snapshot JSON (it has no comments), the open fix PR with its comments is in pr-for-$n.md, and the pages the body links are given as test-record or linked-trace files. Runs of the body's own steps made by this lane (14 Dec 2026, and 15 Dec 2026 for #11386) are given as proof-README and proof-run files where they exist: that folder is what PROOF_URL in the fold will point to (the publisher replaces it with the permalink), and the fold must match its run.log. Check every fact, number and command of the new body against those files, say what a maintainer would miss or want dropped, and check that no sentence a person quoted was changed. Our PR for the issue is open, so the issue is meant to stay short and point to it. About the Models used line: finding and verification come from attribution-$n.json (the PR's entry counts where the body cites the PR's test record), plus the model of this lane where a 14 Dec run of the steps is folded in; the review list names every model that completed a critique of this text in the earlier rounds of this council (critics that failed or only returned their routing sentence are left out), plus Gemini 4 Carbon, because council.py's pool for this round is GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (the author's model is excluded and no Fable route is up); if a critic of this round fails, or this round adds a model that is not named, the line is corrected and one more round runs. Round 3 first started on 15 Dec 2026 at 10:39 UTC and was cut off at 10:44 UTC when the lane's run ended; where one of its critiques had finished, it and the answers to it are in RESPONSES-round-3-interrupted.md, and round 3 was then run again on the revised text. The text was written by Claude Fable 5.2 and revised by Claude Opus 5.5 (refusal fallback on 14 Dec, writer gate on 15 Dec while Fable 5.2 is unavailable). A 'title wording by Gemini 4 Neon' clause stays only where the posted title is still Gemini's wording, because the brief allows a new title only where the kind tag changed."
ctx=(--context "$d/PLAN.md" --context "$d/title.current.txt" --context title-history.json)
[ -f "$d/title.txt" ] && ctx+=(--context "$d/title.txt")
[ -f "$d/title.proposed.txt" ] && ctx+=(--context "$d/title.proposed.txt")
for f in "$d"/ctx/*; do ctx+=(--context "$f"); done
pf="proof-for-publish/QubesOS__qubes-issues__$n-steps"
if [ -d "$pf" ]; then
  cp "$pf/README.md" "$d/proof-README-$n.md"
  cp "$pf/run.log" "$d/proof-run-$n.log.txt"
  ctx+=(--context "$d/proof-README-$n.md" --context "$d/proof-run-$n.log.txt")
fi
for r in $(seq 1 $((round - 1))); do
  resp="/srv/lanes/council/$item/round-$r/RESPONSES.md"
  if [ -f "$resp" ]; then
    cp "$resp" "$d/RESPONSES-round-$r.md"
    ctx+=(--context "$d/RESPONSES-round-$r.md")
  fi
done
python3 /srv/lanes/council.py --item "$item" --round "$round" --kind prose --repo QubesOS/qubes-issues \
  --author "$author" --question "$q" "${ctx[@]}" "$d/body.md" > "$d/council-round-$round.out" 2>&1
rc=$?
echo "$(date -u +%FT%TZ) DONE issue=$n round=$round rc=$rc $(grep -E '^COUNCIL-RESULT' "$d/council-round-$round.out" | cut -c1-160)" >> council-events.log
