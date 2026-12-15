# Plan: body of QubesOS/qubes-issues#11319

Author: anthropic/claude-opus-5-5 (refusal fallback for anthropic/claude-fable-5-2, which declined this turn). Title unchanged: the kind tag did not change (sec:mid, unchanged).
State: core-admin#999 open; marmarek's review of 11 Dec is about code shape, not the finding.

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
Grounds first; keep the verbatim excerpt (no lab names) in Actual, the verified re-save workaround, PR and trace links; drop folds with lab vocabulary. Reboot is not claimed because only a qubesd restart was run.

## Choice
A. Model line from RESUBMIT-ATTRIB/attribution.json; review lists earlier known reviewers plus this council's critics; text by Claude Opus 5.5.

## Decision after council round 1 (Opus 5.5)
GPT and Fable blocked on the test-machine-only ping address, late grounds, the missing fold and the text credit (Gemini critics returned nothing). Choice: A amended. Grounds first in QSB form; ADDR placeholder; numbered steps from the recorded run; decisive lines in Actual; one fold with the stock run and the workaround; raw file linked; model line credits the original title's author.

## Decision after council round 2 (Fable 5.2)
All three critics (GPT 6.3 Astra, Claude Fable 5.2, Gemini 4 Carbon) blocked on one sentence: "The access lasts until the qube's rules are saved again." names one end condition, and the code at v4.3.53 has more (a reload, a start of the qube or of sys-firewall). Choice: A amended, unchanged. The summary now gives the general condition ("until qubesd next writes the qube's rules to sys-firewall"), and the workaround paragraph says which case was tested (saving) and which follow from the code (untested). Steps lead-in is an instruction with `<ADDR>` as placeholder. Text credit: Claude Opus 5.5 and Claude Fable 5.2.

## Decision after the first run of round 3 (Fable 5.2)
The run was stopped with two of three critiques in (Claude Opus 5.5 and GPT 6.3 Astra, no blocking point). Their wording points are applied: "while the rule is still active", an "Only qubes with such a rule are affected" sentence for how common, "no longer removes the rule ... when the rule expires", the pronoun in the test sentence, a shorter sentence on the untested ways to end the access, and a line anchor on the raw-file link. The --reload workaround was not run (it needs a qubesd restart on a shared lab). Choice unchanged: A amended. Round 3 runs again in full.

## Decision after round 3 (Opus 5.5, 15 Dec)
Round 3 was clean (GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5). Choice unchanged: A amended. Applied: "a temporary allow rule", qubesd named as the subject of the restart sentence, "an IP address", one untested workaround (`--reload`, code path checked) instead of three, and Gemini 4 Neon in the review list. Rejected: naming the lazy loading of rules in the cause pointer (the PR carries the mechanism). Round 4 confirms the text.
