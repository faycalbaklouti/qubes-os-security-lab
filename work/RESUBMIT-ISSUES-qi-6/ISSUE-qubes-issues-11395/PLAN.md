# Plan: new body for QubesOS/qubes-issues#11395

Author: anthropic/claude-opus-5-5. Facts and placement: FACTS.md. Current body: current-body.md (452 visible words; fails only the model-line check; WARNs: a 38-word first sentence, semicolons, three-identifier sentences).

## Problem

No PR exists or is planned, so the issue carries the report itself. The content is right and was checked live, but the visible part shows three examples (two rule tables, a video, a screenshot), the first sentence is long, and the trailer is missing.

## Decisions and options

D1, examples in the visible text.
- a (proposed): Actual keeps the two rule tables (the decisive output: the rule gone, then back). The video stays, under Additional information, because the bug is a sequence with a wait (media rule: video when it shows a sequence or timing). The screenshot of the reopened window moves to the proof page; the sentence about "0 min" stays.
- b: keep all three as now.
- c: drop the video too.
- Trade-off: D1.3 asks for one example; the tables prove the claim on their own, the video shows the clicks a reviewer would otherwise have to reproduce with a 75-second wait.

D2, first sentence. a (proposed): "Qube Settings starts a new "Allow full access" period when you click OK after Apply, even if the first period has already ended." Then the effect and the non-security note in short sentences (S6, no semicolons).

D3, cause. One sentence in Additional information, marked as what the code does, plus the main-branch note (same code, unit test only).

D4, fold. Keep the one per-step run log fold as it is (verbatim, role names only: `work-test`, `test-netvm`).

## Maintainers' preference (evidence)

- ISSUES.md s. 3: "Thing, symptom, condition" titles and summaries; #11160 and #11113 (GUI bugs with click-level steps) were fixed fast.
- AGENTS.md 6a and the media study: video only for a sequence, whole screen, with visible input.
- ISSUES.md s. 4: Actual is a sentence plus the verbatim output.

Choice: D1a, D2a, D3, D4.

## Decision after round 1

D1a (video kept under the media rule, screenshot linked from '0 min'); D2a in three sentences; D3 with a permalink to apply_rules() at 55a87fe and no unit-test claim; D4. Every critic point is answered in RESPONSES-round-1.md.

## Decision after round 2

Revised as answered in RESPONSES-round-2.md.

## Decision after round 3

Revised as answered in RESPONSES-round-3.md.
