# Plan: new body for QubesOS/qubes-issues#11394

Author: anthropic/claude-opus-5-5. Facts and placement: FACTS.md. Current body: current-body.md (248 visible words; FAILs on lab qube names in three folds and the missing model line; ends its Additional information with an offer).

## Problem

There is no PR and none will be offered (non-security submissions are stopped). So the issue itself has to carry the cause and the one-line fix in words, with the evidence that the fix was tested, but without an offer, without lab names, and without four folds of which three belong to the proof page.

## Decisions and options

D1, the fix. a (proposed): name the faulty line and the one-line change in Additional information, say where it was tested and the one limit (title field only), and link the tested patch in the proof folder. b: keep "A one-line PR with a unit test is ready if you want it" (T4 offer; a PR is not planned). c: drop the fix. Trade-off: c costs the maintainer the diagnosis we already have; the project's own issues carry such diffs (ISSUES.md s. 8, #11107: "local diff in Additional information", fixed in 4.7 days).

D2, first sentence. a (proposed): `A PDF whose title contains "Pages:" can't be converted.` Quoted text instead of a backticked token, no function name (D6 row 3).

D3, the fold. a (proposed): one fold, TEST 3 of the shipped 2.2.1 run (excerpt from its heading, full file linked). b: keep the main and patched folds. Trade-off: the patched results are one sentence plus the proof table; b adds 150 lines and lab names.

D4, verification sentence. One sentence with the release, the two RPMs, the four results and the one limit; numbers only where they decide (1/1, one page; three pages out).

## Maintainers' preference (evidence)

- #11107 (ISSUES.md s. 8): summary names the cause, local diff in Additional information, fixed without a comment.
- T4 and CHC: no offers ("if you want"), ask with a question or not at all.
- ISSUES.md rule 8: Additional information holds a cause pointer and the one folded trace.

Choice: D1a, D2a, D3a, D4.

## Decision after round 1

D1a with a permalink to server.py line 146; D2 revised (observable first sentence, 'every line' kept as the code does that, frequency sentence dropped); D3a with versions, code line and metadata lines; D4 split into short sentences. Every critic point is answered in RESPONSES-round-1.md.

## Decision after round 2

Revised as answered in RESPONSES-round-2.md.

## Decision after round 3

Revised as answered in RESPONSES-round-3.md.

## Decision after round 4

Round 4 was clean. The review list must name Gemini 4 Carbon, which completed its first review in round 4; with that fix the factual points were applied (RESPONSES-round-4.md). Round 5 is a confirmation round limited to these edits.
