# Model sources for QubesOS/qubes-core-admin#1036

Written 15 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-PROSE-core-admin). Where each model in the line comes from.

The line:

    Models used: finding by Claude Opus 5.5, verification by Claude Fable 5.2, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5.

## This revision

- Finding: Claude Opus 5.5 (attribution.json, lane EXP-U27; FACTS.md agrees).
- Verification: Claude Fable 5.2 (attribution.json and FACTS.md, lane EXP-U27-ver, the live proof; this revision's unit arms and CI also Claude Fable 5.2).
- Patch: Claude Fable 5.2 (runtime code in EXP-U27-ver; the test trim and commit message in RESUBMIT-CODE-core-admin).
- Review: Claude Opus 5.5 and Gemini 4 Neon (attribution.json: earlier judges and the Gemini review lane), GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 (shape rounds 1 and 2, COUNCIL/RESUBMIT-CODE-core-admin-1036/), prose council critics GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon.
- Text: Claude Opus 5.5 (this lane). The earlier body's text models (Claude Fable 5.2, Claude Opus 5.5) are not named: none of that text ships.

## Critics by round

Prose council critics with a completed critique: round 1 (plan) GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon; round 2 GPT 6.3 Astra only (incomplete: both Gemini critics timed out). Claude Fable 5.2 returned nothing in round 1. Code council: GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 in shape rounds 1 and 2. So every reviewer in the line completed at least one critique of this item.

## Earlier steps, from RESUBMIT-ATTRIB/attribution.json (generated 2026-12-14T14:51Z)

Line there: Models used: finding by Claude Opus 5.5, verification by Claude Fable 5.2, patch by Claude Fable 5.2, review by Claude Opus 5.5 and Gemini 4 Neon, text by Claude Fable 5.2 and Claude Opus 5.5.

### finding

- Claude Opus 5.5 (share 1, 656 messages) in EXP-U27 [st_01a26ff8]; evidence: session-counts. Basis: judge-queue item EXP-U27-expire-after-suspend-pr (kind new-pr, lane EXP-U27); finder lane by name

### verification

- Claude Fable 5.2 (share 1, 628 messages) in EXP-U27-ver [st_01a272a5]; evidence: session-counts. Basis: judge-queue item EXP-U27-expire-after-suspend-pr: planned files sit in verifier lane EXP-U27-ver

### patch

- Claude Fable 5.2 (share 1, 628 messages) in EXP-U27-ver [st_01a272a5]; evidence: session-counts. Basis: judge-queue item EXP-U27-expire-after-suspend-pr (kind new-pr, lane EXP-U27); planned patch file in this lane

### review

- Claude Opus 5.5 (share 1, 15 messages) in JQ-EXP-U27-PR-POST [st_01a27428]; evidence: session-counts. Basis: judge-queue item EXP-U27-expire-after-suspend-pr (kind new-pr, lane EXP-U27); independent judge JQ-EXP-U27-PR-POST
- Claude Opus 5.5 (share 1, 71 messages) in JQ-EXP-U27-ver [st_01a27402, st_01a2740c]; evidence: session-counts. Basis: judge-queue item EXP-U27-expire-after-suspend-pr (kind new-pr, lane EXP-U27); independent judge JQ-EXP-U27-ver
- Gemini 4 Neon (share 1, 21 messages) in EXP-U27-PR-GEMINI-REVIEW [aws2:EXP-U27-PR-GEMINI-REVIEW]; evidence: session-counts. Basis: judge-queue item EXP-U27-expire-after-suspend-pr (kind new-pr, lane EXP-U27); review lane named in the done record

### text

- Claude Fable 5.2 (share 1, 628 messages) in EXP-U27-ver [st_01a272a5]; evidence: session-counts. Basis: judge-queue item EXP-U27-expire-after-suspend-pr (kind new-pr, lane EXP-U27); planned body in this lane
- Claude Opus 5.5 (share 1, 15 messages) in JQ-EXP-U27-PR-POST [st_01a27428]; evidence: session-counts. Basis: judge-queue item EXP-U27-expire-after-suspend-pr (kind new-pr, lane EXP-U27); judge JQ-EXP-U27-PR-POST edited and posted the final text
- Claude Opus 5.5 (share 1, 71 messages) in JQ-EXP-U27-ver [st_01a27402, st_01a2740c]; evidence: session-counts. Basis: judge-queue item EXP-U27-expire-after-suspend-pr (kind new-pr, lane EXP-U27); judge JQ-EXP-U27-ver edited and posted the final text


## Check reruns of 15 Dec 2026

Claude Opus 5.5 (this lane) ran the unit arms and the container run again on the final commit and its parent, to keep the complete logs (proof-for-publish/QubesOS__qubes-core-admin__1036-checks). That is a verification step, so the line names Claude Opus 5.5 under verification as well.
