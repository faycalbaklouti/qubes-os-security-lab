# Model sources for QubesOS/qubes-core-admin#1029

Written 15 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-PROSE-core-admin). Where each model in the line comes from.

The line:

    Models used: verification by Claude Opus 5.5 and Claude Fable 5.2, patch by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5.

## This revision

- Finding: users (QubesOS/qubes-issues#6829, reported in 2021); attribution.json rule: a finding that came from a person is left out of the line.
- Patch: Claude Fable 5.2 (design, qubes/app.py, the check, the commit message) and Claude Opus 5.5 (about 14 test lines and one docstring word, kept by Fable). Source: /srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-admin/PR-1029/FACTS.md, section "Models, for the disclosure line".
- Verification: Claude Opus 5.5 (earlier reproduction and proof, attribution.json; the first live run of this revision, FACTS.md) and Claude Fable 5.2 (second live run, unit arms and CI, FACTS.md).
- Review: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 in the code council (FACTS.md and COUNCIL/RESUBMIT-CODE-core-admin-1029/round-*/SUMMARY.md); prose council critics GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon. attribution.json also names Claude Opus 5.5 for the earlier judges' reviews.
- Text: Claude Opus 5.5 (this lane).

## Critics by round

Prose council critics with a completed critique: round 1 (plan) GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon; round 2 none (all three ended without a verdict); round 3 GPT 6.3 Astra and Gemini 4 Neon (Gemini 4 Carbon timed out). Claude Fable 5.2 returned nothing in round 1. Code council: GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, with two Gemini critiques (Neon, Carbon) in patch round 3. So every reviewer in the line completed at least one critique of this item.

## Earlier steps, from RESUBMIT-ATTRIB/attribution.json (generated 2026-12-14T14:51Z)

Line there: Models used: verification by Claude Opus 5.5, patch by Claude Opus 5.5, review by Claude Opus 5.5, text by Claude Opus 5.5.

### finding

- none (problem reported by a person) (share null, - messages) in IF10-6829-REWORK; evidence: person. Basis: judge-queue item IF10-6829-pr-v2 (kind new-pr, lane IF10-6829-REWORK): issue-fix lane for a problem a person reported

### verification

- Claude Opus 5.5 (share 1, 324 messages) in IF10-6829-REWORK [st_01a27011]; evidence: session-counts. Basis: judge-queue item IF10-6829-pr-v2 names proof folder QubesOS__qubes-core-admin__hvm-stubdom-netvm-change-v2, produced in this lane

### patch

- Claude Opus 5.5 (share 1, 324 messages) in IF10-6829-REWORK [st_01a27011]; evidence: session-counts. Basis: judge-queue item IF10-6829-pr-v2 (kind new-pr, lane IF10-6829-REWORK); planned patch file in this lane

### review

- Claude Opus 5.5 (share 1, 50 messages) in JQ-IF10-6829-REWORK [st_01a272a3]; evidence: session-counts. Basis: ACTIONS 2026-12-14T03:55 create: judge JQ-IF10-6829-REWORK opened it
- Claude Opus 5.5 (share 1, 31 messages) in SEC-GROUNDS-20261214 [st_01a272c9]; evidence: session-counts. Basis: ACTIONS 2026-12-14T04:37 edit: SEC-GROUNDS-20261214 edited the body or title (judge reviewed the drafted change before applying it)

### text

- Claude Opus 5.5 (share 1, 324 messages) in IF10-6829-REWORK [st_01a27011]; evidence: session-counts. Basis: judge-queue item IF10-6829-pr-v2 (kind new-pr, lane IF10-6829-REWORK); planned body in this lane
- Claude Opus 5.5 (share 1, 50 messages) in JQ-IF10-6829-REWORK [st_01a272a3]; evidence: session-counts. Basis: ACTIONS 2026-12-14T03:55 create: JQ-IF10-6829-REWORK opened the item
- Claude Opus 5.5 (share 1, 31 messages) in SEC-GROUNDS-20261214 [st_01a272c9]; evidence: session-counts. Basis: ACTIONS 2026-12-14T04:37 edit: SEC-GROUNDS-20261214 edited the body or title


## Check reruns of 15 Dec 2026

Claude Opus 5.5 (this lane) ran the unit arms and the container run again on the final commit and its parent, to keep the complete logs (proof-for-publish/QubesOS__qubes-core-admin__1029-checks). The line already names Claude Opus 5.5 under verification.
