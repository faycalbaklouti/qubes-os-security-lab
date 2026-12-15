# Plan: new body for QubesOS/qubes-core-admin#1014

Author of the text: Claude Opus 5.5 (writer gate; Fable unavailable). Inputs: code lane FACTS.md, DECISION.md, the final
commit cd7808ed (tree 6481b6cf), the proof folder for publication (README.md, traces.md, raw/).

## Problem

A disposable keeps the guivm-*/audiovm-* tag of the system default when its disposable template uses another GUI or
audio qube, or none, so policy rules written for that tag match it. The body of 12 Dec describes the old commit and an
old run; it has to be written again from the facts of the revision (one commit, +46 -1, handlers kept, tests new).

## What the reader needs first

What the user sees (a disposable treated as belonging to the wrong GUI or audio qube), who has it (only systems with a
GUI or audio domain, which are opt-in), the cause in one sentence, the fix in behaviour terms, and how it was verified.

## Options

A. Commit body plus verification (D2.1 one-commit form): 2 short paragraphs from the commit message in my own words,
   one verification sentence with the proof link, then folds. About 90 visible words, no table.
B. As A plus one three-row table (D1.3 one example): tags without and with the commit for the two cases that matter
   (template on another GUI qube; template on dom0 while the default is a GUI qube) and the admin.vm.List answer.
   About 140 visible words.
C. Full story: all four cases, must-keep-working list, environment. About 300 visible words.

## Trade-offs

- A is the closest to the repository's norm (guide: contributor median 61, long past 120) but hides the decisive
  observation (which tags and what the policy does) inside the folds.
- B shows the claim once, visibly, in a table; it costs about 50 words.
- C repeats the folds and the proof README; maintainers called this "verbose" (#905) and "unfiltered LLM output".

## Maintainers' preference (evidence)

- Guide section 6: plain paragraphs, no headings, visible text near 60 words, long past 120; our folds after it.
- #905 (ben-grande): AI "tends to generate very verbose descriptions"; #1006: "write the PR description ... instead of
  making AI do it". #834 (contributor, merged): cause, consequence, then a short reproduction.
- D2.3: state the release (4.3 is affected and the commit cherry-picks onto release4.3), the one limitation (an
  explicit guivm on the disposable still also gets the template's tag), the untested part (test-gui is an ordinary
  qube, not sys-gui).

Preferred: B, kept short. Sentence 1 without code names. Kind stays [bug:mid] (SEC-KIND-XFAM/final has no change for
#1014 or #11371), so no security claim: the policy match is stated as the observed behaviour, and the summary asks
the kind judge to look again because the run of 14 Dec shows a cross-qube call.

## Folds (full traces, user rule)

Setup (policy line), run 1 without the commit, run 2 with it, run 3 without it again (from traces.md as published),
and one fold with the unit arms, the release4.3 cherry-pick and CI's commands (raw/unit-arms.txt,
raw/release43-cherry-pick.txt, raw/ci.txt). Links: PROOF_URL for the proof README (the publisher replaces it).

## Trailer

`Fixes QubesOS/qubes-issues#11371`, the model line from attribution.json plus the rework, `Written with AI assistance.`

## Decision (after round 1)

Option B, short: one three-row table, both settings per row, the RPC result in the next sentence. Kept from the
critiques: base caveat, the policy-line limitation, what the test doesn't cover, the release4.3 line, separate unit,
cherry-pick and CI folds, the set-up merged into run 1. The kind stays [bug:mid] (bound to SEC-KIND-XFAM/final; the
re-judgement request goes to the orchestrator). Answers: council/round-1-RESPONSES.md.
