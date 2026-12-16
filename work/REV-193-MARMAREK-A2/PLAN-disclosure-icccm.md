# PLAN: REV-193-MARMAREK-A2-revision-icccm, disclosure-sentence hold (16 Dec 2026, ~17:55 UTC)

Author: Claude Opus 5.5 (this session, PI_MODEL=claude-opus-5-5).

## The hold (verbatim reason, abridged)

Code, commits and council are ready (tree 04b30a80, shape round "ship", commit-msg 0/0), but
`style-check --kind pr-body` now FAILs the body: its closing sentence does not name the models that
wrote and reviewed the code and the text, which the 16 Dec rule requires on a PR. Rewrite only the
disclosure sentence from the r4 proof page's model list, run style-check to 0 FAIL, and requeue with
the same tree and bundle.

## Scope

Change one line: the last line of `body-icccm.md`. Nothing else changes: tree 04b30a80, commits
b3116024 and b128b31c, the bundle, commit messages, patch, title, proof page and reply all keep their
hashes. The body keeps its three proof links at tracker commit 1229df25. The pipeline put them there
when it replaced TRACKER_SHA.

## Facts the sentence must carry (from the r4 proof page's "Models used, per step" line)

- Finding: Gemini 4 Carbon, by reading the code.
- Code and tests: Claude Opus 5.5 rewrote the first commit (the override-redirect check, tree acc76afa) and
  wrote the earlier tests. Claude Fable 5.1 wrote the two new commits (handle_unmap() and the withdraw) and the
  run 7 tests and test programs, and ran run 7.
- Code reviews: GPT 6.3 Astra did the plan and patch reviews. Gemini 4 Neon reviewed the final tree 04b30a80.
- Text: drafted by Claude Fable 5.1 and revised by Claude Opus 5.5, reviewed by GPT 6.3 Astra.
- Nothing was checked by hand (true: no person ran or read the tests). The proof page lists the model for each step.

## Options

1. Name only the writing models. Rejected: the hold and the rule ask for the reviewers too.
2. One sentence covering finding, code and tests, reviews, text and the hand check, then "the proof page
   lists the model for each step". Chosen. It meets the rule (one closing sentence with model names) and matches
   the proof page.
3. Put the full per-step list in the body. Rejected: the 15 Dec form keeps the per-step list on the proof page,
   and style-check warns on a `Models used:` line in a body.

## Draft line

Written with AI assistance: Gemini 4 Carbon found the bug; Claude Opus 5.5 rewrote the first commit and wrote the earlier tests; Claude Fable 5.1 wrote the other two commits and the final tests and ran them; Claude Fable 5.1 drafted this text and Claude Opus 5.5 revised it; GPT 6.3 Astra reviewed the plan, the patches and this text, and Gemini 4 Neon reviewed the final tree; nothing was checked by hand, and the proof page lists the model for each step.

Round 1 and 2 answers: RESPONSES.md of each round. Points about line 1, the trace folds and other body sentences are outside this hold. They go to the orchestrator in the item's notes, unchanged here.

## Checks

- `council.py --kind plan` on this plan (item REV-193-MARMAREK-A2-icccm-disclosure, round 1).
- `council.py --kind prose` round 3 of REV-193-MARMAREK-A2-icccm-body, cut-only, with the title. Take a cut only
  where it keeps the rule's required facts.
- `style-check --kind pr-body` to 0 FAIL. Expect one WARN for sentence length, because the rule asks for one sentence.
- Requeue the item in place: new body sha256, the same tree, bundle and every other hash. Then STATUS done.
