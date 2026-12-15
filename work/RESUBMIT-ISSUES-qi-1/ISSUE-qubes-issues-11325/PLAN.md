# Plan: body of QubesOS/qubes-issues#11325

Author: anthropic/claude-opus-5-5 (refusal fallback for anthropic/claude-fable-5-2, which declined this turn). Title unchanged: the kind tag did not change (sec:high, unchanged).
State: No open PR: qubes-vmm-xen#227 and #228 closed (marmarek: Qubes applies the official Xen patch). The issue carries the explanation..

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
Grounds first in QSB style (compromised device-model stubdomain, boundary stubdomain -> other domains, needs a separate QEMU compromise, default sys-net/sys-usb; shown with lab-given root in sys-usb-dm). Hypercall steps as before (already public), three decisive lines, cause in two sentences, patch permalink instead of blob/main, post-patch result, the #227 decision.

## Choice
A. Model line from RESUBMIT-ATTRIB/attribution.json; review lists earlier known reviewers plus this council's critics; text by Claude Opus 5.5.
