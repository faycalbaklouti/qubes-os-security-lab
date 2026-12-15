# Plan: body of QubesOS/qubes-issues#11321

Author: anthropic/claude-opus-5-5 (refusal fallback for anthropic/claude-fable-5-2, which declined this turn). Title unchanged: the kind tag did not change (sec:mid, unchanged (XFAM note on core-agent-linux#711 says #11321 concerns dom0 firewall rules; no change)).
State: core-agent-linux#704 open, no review.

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
Grounds first; numbered steps from the run; cause in two sentences; drop the long conntrack lines and folds.

## Choice
A. Model line from RESUBMIT-ATTRIB/attribution.json; review lists earlier known reviewers plus this council's critics; text by Claude Opus 5.5.

## Decision after council round 1 (Opus 5.5)
All three critics found that the text implemented option A without its own promise (decisive verbatim lines in Actual) and without the one fold D3.7 asks for when an issue claims a live result; the reason given above against a fold was wrong, because #704's folds are a different run. Choice: A amended. Actual shows the decisive lines of this issue's stock run; one fold carries that run (trace 12, header lines and test IDs left out), with the raw file linked in addition; steps follow the recorded run. Ben's steer on pointer issues: qubes-description-quality D3.1 [B12] (Qubes public chat, 12 Dec, no archive link).

## Decision after the stopped round 2 (15 Dec, Claude Opus 5.5)
Both critics of the stopped run blocked on the evidence: trace 12's TCP part had HTTP=000 before and after the change, and its steps reset the reader's own qube. Choice: A amended again. The steps now create three throwaway qubes and were run as written on stock 4.3.48 (run.txt, by Claude Fable 5.2 on 14 Dec), and Actual and the one fold come from that run. UDP is named as untested.

## Decision after round 2, second run (Opus 5.5, 15 Dec)
GPT and Neon blocked on the restored overclaim ("a port inside a blocked range"); GPT also on the cleanup that could remove existing qubes, the log-growth criterion and "tracked connections". Choice: A amended, unchanged. Applied: "some ports", a names-must-be-unused line with a failure instruction, Expected stated as echoes and replies with #4141 (commit 292a8ac1) as the design source, "established and related traffic", the default scope, the template, imperative step openers, and the PR's ping numbers. Kept: the verbatim visible block (shortened command lines would differ from the steps).
