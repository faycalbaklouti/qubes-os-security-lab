# Plan: body of QubesOS/qubes-issues#11348

Author: anthropic/claude-opus-5-5 (refusal fallback for anthropic/claude-fable-5-2, which declined this turn). Title unchanged: the kind tag did not change (bug:low, unchanged).
State: core-admin#1005 merged; issue open until the update reaches stable (updates-status#7106).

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
Drop the 'Corrected 12 Dec' diary and the code-heavy cause paragraph; steps as re-run (fedora-44-xfce); one-sentence cause; PR and proof link.

## Choice
A. Model line from RESUBMIT-ATTRIB/attribution.json; review lists earlier known reviewers plus this council's critics; text by Claude Opus 5.5.

## Decision after council round 1 (Opus 5.5)
All three valid critics blocked: "but no volumes" contradicted the proof (qvm-volume list shows four volumes; LVM has none), the body had no verbatim output and no fold, the "Full log" link went to a summary, and the model line left out the title's author. Choice: A amended. The issue's steps were run again today on stock qubes-core-dom0 4.3.53 with the issue's own qube name; Actual shows the decisive lines, one fold carries the complete transcript, and a new proof folder holds the raw log (TRACKER_SHA link). The unshown reboot claim is gone; the qrexec @dispvm path is named as untested. This revision is by Claude Opus 5.5.

## Decision after council round 2 (Fable 5.2)
One blocking point, from Claude Fable 5.2: the sentence about `main` was wrong (the revert is on `main` too; #867 brought the cleanup back there for unnamed disposables). Checked in git and corrected. Non-blocking points applied: "An unnamed disposable" in the summary, the leftover described in one sentence within what `lvs` showed, a workaround that names one leftover, the version in the Fix line linked to updates-status#7106, the raw-log line after the fold. Choice unchanged: A as amended. This revision is by Claude Fable 5.2, so round 3 runs with Claude Opus 5.5 as the Anthropic critic.

## Decision after council round 3 (Fable 5.2)
Clean. Non-blocking points applied to four sentences: the summary without the repeated noun, an Actual lead that names the error exit instead of the traceback (the traceback also appears after the fix), the leftover described without "only", and the cause paragraph tied to 4.3.53 instead of the branch. Round 4 confirms.
