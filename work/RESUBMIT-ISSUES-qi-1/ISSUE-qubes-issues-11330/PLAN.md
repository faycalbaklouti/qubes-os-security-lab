# Plan: body of QubesOS/qubes-issues#11330

Author: anthropic/claude-opus-5-5 (refusal fallback for anthropic/claude-fable-5-2, which declined this turn). Title unchanged: the kind tag did not change (bug:low, unchanged (dom0-local)).
State: gui-daemon#191 open.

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
Short pointer: symptom, not-security sentence, one command, abort lines, cause in two sentences, PR and trace link.

## Choice
A. Model line from RESUBMIT-ATTRIB/attribution.json; review lists earlier known reviewers plus this council's critics; text by Claude Opus 5.5.

## Decision after council round 1 (Opus 5.5)
Both valid critics blocked on the reproducer: without `-f` the command forks and the assertion goes to the daemon log, and the ASan claim had no linked evidence; Gemini also asked that the steps cover the allocation bug the title leads with. Choice: A amended. Two numbered steps with `-f` (empty value, 1000 values), both run as written on stock qubes-gui-daemon 4.3.20 in this lane; Actual shows the two abort lines; one fold carries the complete transcript with a 3-value control; the mixed trace link is gone. Correction to the options above: the old folds did not repeat the PR's folds (they held a container ASan run, the 4.3.18 run and an earlier patch); option B stays rejected for their lab paths, audit IDs and superseded post-fix output. This revision is by Claude Opus 5.5.

## Decision after council round 2 (Opus 5.5)
One blocking point (GPT 6.3 Astra): no raw-log permalink for the new run. Choice unchanged (A amended). The transcript becomes a tracker proof folder (proof-for-publish/QubesOS__qubes-issues__11330__stock-4.3.20/), linked from the fold with the TRACKER_SHA token that the judge replaces when publishing. Summary now gives symptoms only, "interface qube" replaces the outdated "GUI domain", Expected and Actual use "exit" and "fail" for the two outcomes. This revision is by Claude Opus 5.5.

## Decision after council round 3 (Opus 5.5)
Clean. Non-blocking points applied: one term ("lists an empty value"), one not-security sentence, the daemon as the subject of Expected; the proof README now says where 9999 comes from, which repositories carry 4.3.20 (and the 4.3.18 line number), the KSM state and the reviewers. Round 4 confirms. This revision is by Claude Opus 5.5.
