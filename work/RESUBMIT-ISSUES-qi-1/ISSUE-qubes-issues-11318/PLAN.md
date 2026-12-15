# Plan: body of QubesOS/qubes-issues#11318

Author: anthropic/claude-opus-5-5 (refusal fallback for anthropic/claude-fable-5-2, which declined this turn). Title unchanged: the kind tag did not change (sec:high, unchanged (no XFAM or sweep change)).
State: core-admin#1000 open, no maintainer review.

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
Grounds first (attacker: malicious program in a named disposable; boundary: sys-firewall policy outside the qube; precondition: named disposable of a firewalled disposable template plus a qubesd restart, reboot or restore; shown: HTTP to a server outside Qubes after restart). Keep steps, short Expected/Actual, cause in two sentences, PR and trace links. Drop the 16 KB fold: it carries lab host names and lab qube names (check 8); the PR carries the before/after traces.

## Choice
A. Model line from RESUBMIT-ATTRIB/attribution.json; review lists earlier known reviewers plus this council's critics; text by Claude Opus 5.5.

## Decision after council round 1 (Opus 5.5)
All three critics found claims beyond the evidence (restore and reboot named as shown; "full network access" from a listing), and two blocked on the missing fold. Choice: A amended. The summary claims only the shown case (named disposable halted across a qubesd restart, then started, reaches a server); reboot is stated as the same mechanism, untested; restore as shown in core-admin#1000 (still `drop`, no firewall.xml). Steps are the traced commands; Actual shows the decisive lines; one fold carries the cleaned run with the workaround; the raw file is linked in addition.

## Decision after council round 2 (Opus 5.5)
All three critics blocked on precision: an unshown "has to be halted" limit, a restore sentence that inferred network behaviour from a listing, and the rule change dated to the next start instead of the restart; Gemini also on undeclared trace edits. Choice unchanged (A amended); the text now states only what was tested, gives the untested cases as "probably" with a code link, declares every edit to the trace, and credits the original title's author.

## Decision after council round 3 (Fable 5.2)
One blocking point was left (GPT 6.3 Astra): the text predicted what happens to preloaded disposables while the fold left out their network test. Choice unchanged (A amended). The text now states that observation and what was not tested, the fold carries the request from the preloaded disposable (trace lines 106-251 without a cut), the cause has its permalink, and "how common" is said outright after a source check of the default salt states. This revision is by Claude Fable 5.2; the model line names both writers.

## Decision after council round 4 (Opus 5.5)
Two critics blocked on one sentence: "I tested network access only for a named disposable" contradicted the request from a preloaded disposable that the fold shows. Choice unchanged (A amended). The visible text now has one tested case (summary) and one untested trigger (reboot); the preloaded disposables are described as observations beside the fold that shows them, without the prediction; "how common" closes Brief summary. The next round is the arbiter round. This revision is by Claude Opus 5.5.

## Decision after council round 5, the arbiter round (Opus 5.5)
Clean. Two non-blocking points were about accuracy (the fold changed "(outside Qubes)" without saying so; "two requests" while the fold shows a third), so they and three wording points are applied, and round 6 confirms the text. The arbiter ruling on the preloaded-disposable prediction (keep it out) is followed. Title, priority and the PR's own body go to the orchestrator.
