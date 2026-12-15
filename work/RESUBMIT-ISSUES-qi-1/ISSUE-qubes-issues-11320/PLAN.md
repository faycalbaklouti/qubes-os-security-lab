# Plan: body of QubesOS/qubes-issues#11320

Author: anthropic/claude-opus-5-5 (refusal fallback for anthropic/claude-fable-5-2, which declined this turn). Title unchanged: the kind tag did not change (bug:mid, unchanged (sweep: hardening, downstream vif* still protected)).
State: core-agent-linux#705 open (openqa-pending); HW42 confirmed the behaviour and corrected the cause; his comments quote only himself, so no quoted sentence of ours is locked.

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
Symptom first; steps exactly as the run did them (dummy interface, counter chain, pings from sys-net); one counter line in Actual; cause per HW42's correction; point to his comments and the PR.

## Choice
A. Model line from RESUBMIT-ATTRIB/attribution.json; review lists earlier known reviewers plus this council's critics; text by Claude Opus 5.5.

## Decision after council round 1 (Opus 5.5)
GPT and Gemini blocked on the missing fold, the narrowing to uplink ingress (HW42: any two non-qube interfaces), the overstated "still dropped", the Fix label and the IP placeholder (Fable and Carbon returned nothing). Choice: A amended. Shown case first, general rule second, IPv6 noted; steps are the traced dom0 commands with a lookup; decisive counter lines in Actual; one fold with the stock run; the raw file's outdated header and second part explained.

## Decision after council round 2 (Fable 5.2)
GPT blocked on the summary reading as a guarantee of delivery and on the unstated test setup; Gemini and Fable blocked on the history sentence that credited #8222's change to the #3644 exemption, on "The same rule" and "I tested it", and on the container bridge example. Choice: A amended, unchanged. The rules are now the subject of the summary (three sentences, no test sentence), the steps state the test setup and the cleanup, the cause names both forward chains, the history follows the two commits (checked), and the caveat on the linked file is inside the fold. Text credit: Claude Opus 5.5 and Claude Fable 5.2.

## Decision after council round 3, first run (Opus 5.5, 15 Dec)
Gemini blocked on "the vif* exemption", which reversed the rule; Opus asked for an explicit cleanup and several wording fixes. Choice: A amended. The steps and the fold now come from one stock run of exactly these steps (address looked up inline, cleanup as step 5, nothing left afterwards); trace 13 and its caveat are gone; the cause paragraph says the second table exists where the qubes-firewall service runs. Text credit: Claude Opus 5.5 and Claude Fable 5.2.

## Decision after council round 3, second run (Opus 5.5, 15 Dec)
Opus (answering for the Fable slot) blocked on the sentence that implied sys-net has no `table ip qubes-firewall`; the source (`qubes-sysinit.sh` lines 9-10) and a read-only check on a stock lab show sys-net has it too. Choice: A amended. The cause paragraph now says every net qube runs the service by default.

## Decision after council round 4 (Opus 5.5, 15 Dec)
Round 4 was clean (GPT 6.3 Astra, Gemini 4 Neon; Gemini 4 Carbon timed out). Two wording points (a step label and one pronoun) were not applied: both readings are true and the skill stops at a clean round 4. Final text: body.md as judged in round 4; the judge replaces only the two TRACKER_SHA tokens.
