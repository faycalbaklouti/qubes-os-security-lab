# Plan: body of QubesOS/qubes-issues#11331

Author: anthropic/claude-opus-5-5 (refusal fallback for anthropic/claude-fable-5-2, which declined this turn). Title unchanged: the kind tag did not change (bug:low, unchanged).
State: core-qrexec#256 open; HW42 asked for one problem per issue (done: #11399); ryrona2 asked for clearer texts.

## Problem
The current body predates the 14 Dec rules: code names in the summary, folds with lab vocabulary ("nested KVM lab", "LIVE LAB ... AWS", lab qube names), editing notes, no model line, and for security items the grounds not leading.

## Options
A. Pointer issue (or, for #11325, a short self-contained issue): symptom or security grounds first in plain words, template headings only, steps a maintainer can paste, one-line Expected, the decisive verbatim lines in Actual, cause in one or two sentences, fix link, one trace permalink, model line, disclosure.
B. A plus the old folds with the full traces.
C. Today's text plus the model line.

Trade-offs: B keeps the traces in the issue but repeats the PRs' folds and carries lab vocabulary (D6 check 8). C keeps code names in the summary and the editing notes (D3.8).

## Maintainers' preference: A
- ben-grande, 12 Dec: an issue is often "better explained with a PR"; when our PR is open the issue points to it.
- issues-qubes.md s.4: human summaries of issues fixed within 30 days have a median of 33 words, Expected 6.
- HW42 on #11331: one problem per issue; ryrona2 on #11331: texts were hard to follow.
- D4.1: a sec item opens with attacker, boundary, precondition and what was shown.

## This issue
Drop the 'Split on' note (D3.8); keep steps, the Expected sentence and the stock log line; evidence tiers in two sentences; PR and proof link.

## Choice
A. Model line from RESUBMIT-ATTRIB/attribution.json; review lists earlier known reviewers plus this council's critics; text by Claude Opus 5.5.

## Decision after council round 1 (Opus 5.5)
All three critics blocked: the grant sentence overclaimed, the UBSan claim had no link, and the steps (prompts left open) would print an empty ident, not the line shown (the code at v4.3.15 logs the slot after the last one in use). Choice: A amended. Two self-contained steps against sys-firewall, run as written today on stock qubes-core-qrexec-dom0 4.3.15; Actual shows the line they printed; one fold carries the complete transcript, with a raw-log link to a new proof folder (TRACKER_SHA); the UBSan harness log is linked where the read past the table is mentioned; no grant explanation. Correction to the options above: #11331's current body has no folds, so option B would add folds, not keep them. This revision is by Claude Opus 5.5.

## Decision after council round 2 (Fable 5.2)
Clean. Non-blocking points applied: the summary names what the log shows (an old identifier or an empty one) and where it comes from in one sentence; three steps with the starting state; one sentence, marked as read from the code, on a slot that was never used; a bare code pointer; the harness link at line 36; one term for the dom0 account; the raw-log line after the fold with the proof README beside it. Round 3 confirms. This revision is by Claude Fable 5.2, so Claude Opus 5.5 is the Anthropic critic.

## Decision after council round 3 (Fable 5.2)
Clean (two "ready", one "ready after the non-blocking changes"). Applied: the harness link now points at the R4.3 build's diagnostic (lines 205-206 of the same log) and its sentence has a short subject; step 2 names the qube; the proof README's review list is up to date. Kept: "With all 256 slots in use". Round 4 confirms the final text.
