# Round 1 (plan) responses: RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11365
Critics: GPT 6.3 Astra failed (empty answer); Gemini 4 Neon answered. Author: Claude Opus 5.5.

## Blocking
1. Disclosure and per-step model list. Accepted for the body: FACTS.md makes the one-sentence disclosure the last line. The per-step model table is written into the proof page by the pipeline from the queue item's models field before the pre-judge. The lab names and host details on the published proof README of QubesOS/qubes-core-admin#1011 are outside this lane (the tracker is read-only here); noted for the judge in the queue item.
2. Fold lab names. Accepted: FACTS.md maps e2e-l4-a11, e2e-l4-b11 and e2e-l4-fws to work-a, work-b and test-firewall, and says so in the fold line.
3. Steps not pasteable / don't match Actual. Accepted: the steps in FACTS.md are plain dom0 commands on sys-firewall (qvm-create, qvm-firewall, qvm-start, qvm-clone, qubesdb-read), not the harness. Actual now holds only what those steps show (both running, action=accept). The packet count needed the harness counter, so it is one sentence marked as from my test, backed by the fold.
4. Title. Accepted: new title "A qube started with the IP of a running qube replaces its firewall rules [bug:low]" (70 characters before the tag, 6-word subject, says that the starting qube replaces the running qube's rules, no clone framing, no NetVM).
5. Wrong comment cited. Accepted: Expected cites marmarek's 12:50 UTC comment (issuecomment-7620971537); FACTS.md already linked it, PLAN.md is corrected.

## Non-blocking
6. Release with package version. Accepted.
7. Problem sentence style in PLAN.md. Accepted as a writing note; the body is written from FACTS.md by the clean-context writer.
8. Additional information: limitation, workaround, no bold labels. Accepted: no limitation placeholder (the issue claims only what ran), workaround in plain words without an untested flag, plain list items.
9. Maintainers' preference links. Accepted: the choice rests on the issue-tracker examples (#11298, #11250, #10819) and marmarek's comments on this issue.
10. Quoted-text note. Accepted: the live body says "static" too, and unman's 12:56 UTC comment quotes our 12:46 reply. No sentence of the live body is quoted, so the rewrite keeps nothing word for word.

## Choice
A, with the new title.
