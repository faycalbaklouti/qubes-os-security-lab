# Plan: new body for QubesOS/qubes-issues#11393

Author: anthropic/claude-opus-5-5. Facts and placement: FACTS.md. Current body: current-body.md (267 visible words; FAILs on seven lab qube names inside the folds and the missing model line).

## Problem

Our fix PR QubesOS/qubes-app-linux-pdf-converter#67 is open and carries the before/after table and five trace folds. The issue repeats most of that (two folds, one of 200 lines) and shows lab qube names. It should be the short user-facing report: what fails, how to see it, the workaround, the PR link, one fold with the observed run.

## Decisions and options

D1, how much stays.
- a (proposed): summary of what the user sees, two-line steps, Expected and Actual as now, workaround, PR link, one fold (shipped 2.2.1, TEST 1 and its control).
- b: as now minus the lab names.
- c: summary and PR link only.
- Trade-off: b duplicates the PR's evidence; c drops the workaround users need while the PR waits.

D2, first sentence. a (proposed): "Converting a PDF stored on another filesystem than the home directory writes the trusted PDF and then fails while archiving the original." No path or function in sentence 1 (D6 row 3); `/tmp` follows in sentence 2.

D3, the fold. a (proposed): an excerpt of the shipped-package log starting at the TEST 1 heading and ending after the TEST 2 control, marked as an excerpt with the full-file link. b: rename the lab qube in the header line. Trade-off: a changes nothing inside the shown lines; b changes a verbatim line.

D4, cause. One clause at most ("the original is moved with a rename, which can't cross filesystems"), and the PR link; the PR explains the code.

## Maintainers' preference (evidence)

- ben (12 Dec): the PR carries the explanation; D3.1 pointer form.
- ISSUES.md s. 4: Expected is a short phrase, Actual a sentence plus the verbatim error; Additional information holds the workaround and the PR link.
- #10819 in ISSUES.md s. 8 (fixed in 7.4 days) carried a workaround in Additional information.

Choice: D1a, D2a, D3a, D4 as proposed.

## Decision after round 1

Plan unchanged; round 1 had no valid critique, round 2 reruns it with the draft body as context. Every critic point is answered in RESPONSES-round-1.md.

## Decision after round 2

Revised as answered in RESPONSES-round-2.md.

## Decision after round 3

Round 3 was clean; the review list and the factual points changed the text (RESPONSES-round-3.md), so round 4 checks it.
