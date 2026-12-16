# Plan: answer to the pre-judge hold on the edit of QubesOS/qubes-issues#11319

Author: anthropic/claude-opus-5-5 (writer gate: Fable unavailable at lane start). Item RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11319, round 1 of its council was a clean prose round on the body alone.

## Problem
The pre-judge held the edit. The council record has no PLAN.md and no round that covered the new title. The body links the proof page of the fix PR (proofs/QubesOS__qubes-core-admin__999), whose model list describes the PR text, not this issue text. The judge found the body itself accurate and clean.

## Options
A. A new, small proof page for the issue, proofs/QubesOS__qubes-issues__11319-v3: each claim of the body with the log lines that show it and links to the full logs at their existing permalinks, then the model for each step of this issue text. The body changes only its proof link, which becomes PROOF_URL. Title as in round 1.
B. Republish the PR's proof folder with an extra section for the issue text, and link the new commit.
C. Keep the proof link and put the model list into the issue body.

## Trade-offs
- A: touches no folder another lane publishes. Every claim in the body stays visible on the linked page: 8 s after expiry, 3 of 3 pings, the 40 s rule still enforced 10 minutes later, and the workaround (shown in tracker traces/11, an earlier run). The full logs are one link further.
- B: the publisher replaces the whole folder, and another lane (REV-999-DEDUP) has its own pending copy of that folder, so one would overwrite the other. It also mixes the records of the PR and the issue.
- C: against the user's 15 Dec rule "One sentence + proof page": the body ends with one disclosure sentence, and the model list belongs on the proof page.

## Maintainers' preference (evidence)
- marmarek (15 Dec, status room): texts are for the package maintainer, and test detail is kept apart from the description. Option A leaves the body as the judge accepted it, apart from one link.
- ben (12 Dec): with our PR open, the issue stays short and points to QubesOS/qubes-core-admin#999. That stays as is.

## Title
"Temporary firewall rules stay enforced after they expire if qubesd restarts first [sec:mid]". It states the symptom and when it happens, has no component prefix, and keeps the issue's tag (the fix PR carries the same). It goes through the prose round together with the body.

## Choice
A. Then round 3: one cut-only prose round with reader test on body.md and title.txt. Round 3 is the last round the council allows.

## Decision after round 2 (16 Dec 2026, claude-opus-5-5)
A. Steps numbered, the fold moved under Additional information, disclosure in one sentence, proof link PROOF_URL to proofs/QubesOS__qubes-issues__11319-v3. Title unchanged. Every point is answered in round-2/RESPONSES.md.
