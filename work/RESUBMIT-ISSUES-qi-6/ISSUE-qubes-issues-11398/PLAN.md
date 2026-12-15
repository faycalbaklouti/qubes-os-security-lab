# Plan: new body for QubesOS/qubes-issues#11398

Author: anthropic/claude-opus-5-5. Facts and placement: FACTS.md. Current body: current-body.md (369 visible words; FAILs: lab qube names in two folds, security grounds missing from the first lines (boundary, what was shown), model line; ends with an offer to open a PR).

## Problem

The issue is `[sec:low]` but opens with the mechanism (`--trusted-key`, `trustdb.gpg`) and puts the attacker and precondition in its second paragraph. No PR exists; the tested patch is in our tracker. The body must lead with the four grounds, keep the reproducer, point to the patch without an offer, and lose the lab names.

## Decisions and options

D1, grounds. a (proposed): first paragraph in the QSB form: "A compromised client qube that may use classic Split GPG (`qubes.Gpg`) can make the backend qube vouch for any key in its keyring towards every other client of that backend." Then the precondition (user-added `qubes.Gpg` policy shared by two or more clients, key already in the keyring, `qubes.Gpg2` not affected) and what was shown (Qubes OS 4.3.2, 2.0.87, client B `TRUST_UNDEFINED` -> `TRUST_ULTIMATE`). b: keep the mechanism first and add "Security grounds:" below. Trade-off: the checker and D4.1 require the grounds in the first lines; b keeps code names in sentence 1.

D2, the patch. a (proposed): link the tested patch and say what it does and what was tested, as a fact. b: keep "I can open it as a PR if you want this approach" (T4 offer). c: queue a PR. Trade-off: c is outside this lane (a security fix PR needs its own patch lane and council, Fable or Opus writer); noted as a follow-up in SUMMARY.md.

D3, the sops side effect. Keep one sentence: it shows that normal use through the wrapper plants the same trust, which a maintainer weighs when choosing a fix.

D4, folds. One fold: the shipped run, sections 1-4, 6 and 8 (no version header, so no lab names). The patched runs are summarized in one sentence with the proof link.

## Maintainers' preference (evidence)

- D4.1, SECURITY-WRITING.md s. 2-3: attacker by role, the boundary, the precondition with whether the default install is affected, what was shown.
- SECURITY-WRITING.md s. 4: no severity words; limits as precise as the impact.
- T4: no offers; marmarek and ben prefer an issue that comes with its PR (AGENTS.md 7g), so the missing PR is a follow-up, not an offer in the text.

Choice: D1a, D2a, D3, D4.

## Decision after round 1

D1a revised (grounds first, control and persistence, corrected precondition from the shipped ask policy, approvals named); D2a; D3 limited to the observed sops run; D4 with section 7 and the selfcheck note. Every critic point is answered in RESPONSES-round-1.md.

## Decision after round 2

Revised as answered in RESPONSES-round-2.md.
