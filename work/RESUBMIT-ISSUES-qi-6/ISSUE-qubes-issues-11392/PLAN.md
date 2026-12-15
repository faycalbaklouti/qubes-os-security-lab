# Plan: new body for QubesOS/qubes-issues#11392

Author: anthropic/claude-opus-5-5. Facts and placement: FACTS.md. Current body: current-body.md (357 visible words; the original text was written by Gemini 4 Neon and must be rewritten; it links only the old mocked-`qvm-*` logs although the grounds paragraph cites the live dom0 run).

## Problem

The issue is `[sec:mid]` and our fix PR QubesOS/qvm-create-windows-qube#102 is open. The issue should open with its four grounds, then be a short pointer to the PR. Today it carries two problems (signature and clean-up), an Expected that is really the fix plus its caveat, and evidence that contradicts its own first paragraph ("Tested against ... mocked `qvm-*` commands" next to "Reproduced on Qubes OS 4.3.2").

## Decisions and options

D1, grounds paragraph.
- a (proposed): keep the four slots of the posted grounds paragraph, reworded only where D0 asks (attacker as subject, effect across the dom0 boundary, precondition, what was shown with its release).
- b: replace with a QSB-style one-sentence Impact only. Trade-off: b drops the "why the printed key doesn't help" clause, which is the part a maintainer needs to see that the existing check is no check.

D2, the clean-up problem (NetVM and policy rule after a failed or interrupted run).
- a (proposed): leave it out of the issue; PR #102 explains it.
- b: one clause in Additional information ("the PR also cleans up ...").
- Trade-off: D3.8 one problem per issue; b warns a reviewer that the PR is wider than the title. I propose a, because the PR text says it in its first paragraph.

D3, steps. As run in the proof (FACTS 7), with the redirect named as the stand-in for a compromised repository. No invented commands beyond what the proof ran (the copy's path is neutral).

D4, Expected. "`install.sh` stops before copying anything to dom0, because the commit it would install isn't signed", sourced from the script's own instruction to check the "Good signature". No caveat about web-UI merges (that is about the fix, PR #102 says it).

D5, evidence. Actual shows the decisive lines; one fold with the stock run (PR #102's fold, names neutral, said so); link the live proof 88e9672 instead of the mocked d99ad3f logs.

## Maintainers' preference (evidence)

- D4.1 and SECURITY-WRITING.md s. 2: attacker as subject by role, the effect across the boundary ("put code into dom0"), the precondition, what was shown.
- ben (12 Dec): the PR carries the explanation; D3.1 pointer form.
- ISSUES.md s. 8: #11331 "Please open separate issues for separate problems."

Choice: D1a, D2a, D3, D4, D5 as proposed.

## Decision after round 1

D1a rewritten (short attacker subject, mechanism clause, release at the end of the reproduction sentence); D2a; D3 with root-filesystem copy, safe.directory and cleanup; D4 quoting the script's own instruction; D5 with the raw-log link in the fold. Every critic point is answered in RESPONSES-round-1.md.

## Decision after round 2

Revised as answered in RESPONSES-round-2.md.

## Decision after round 3

Revised as answered in RESPONSES-round-3.md.
