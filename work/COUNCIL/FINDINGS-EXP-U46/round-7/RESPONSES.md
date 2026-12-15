# Responses to council round 7 (prose), item FINDINGS-EXP-U46

Author of the revisions and of these answers: Claude Opus 5.5.

Round 7 is clean: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon all answered, and none blocked. Two of their
non-blocking points were worth fixing. The advisory spoke of "the two calls" and of "the two places described
above" without describing the second place, and the bullet about the label branch on the audit page left the
HTTP 400 answer implicit. Both are fixed, so round 8 judges the changed text. Every other point is kept as the
critics advise.

## GPT 6.3 Astra

Non-blocking:

- The bullet about the label branch on the audit page should state both outcomes (S6, T7). Fixed: "Without the
  `PR_LABEL` parameter, the handler of the comment checks the version, test, machine and flavor values against
  patterns. With it, the handler checks only the label, and a malformed label gets HTTP 400. For a valid label it
  asks GitLab for a pipeline on `main` with up to 14 allow-listed variables, or answers HTTP 404 when no GitLab
  trigger is configured." Code: `api/gitlab_api.py` lines 440-469 and 511-514 at `75ca7bdb`.
- The advisory precondition, the list-deps sentence, the classification, the evidence and layout, the links and
  the two warnings: kept, as Astra advises. The Arch observation stays off the pages.

Choice: agreed, unchanged.

## Gemini 4 Neon

Non-blocking:

- "the two calls" (advisory, Impact) and "the two places described above" ("Am I affected?") have no antecedent
  (W7, T2). Fixed: the Impact section now says "It does so in two places: when a CI job requests a run, and when
  an `openQArun` comment on a pull request does." The two calls are in `run_test()`, the route `/api/run_test`
  (line 346), and in `run_test_pr()` (line 573). The sentence in "Am I affected?" is now true as it stands.
- The audit page names the label without its parameter and leaves out the HTTP 400 answer (W1, T7). Fixed with
  Astra's point above.

Choice: agreed, unchanged.

## Gemini 4 Carbon

Non-blocking:

- Both round-6 changes match the code, and only the 100-character cap of `is_safe_dep()` is left out, which none
  of the logged examples reaches. Kept: the cap doesn't change the finding, and Astra advises the same.
- Placement, page split, evidence tiers, layout, scrub, links and D0: kept, as Carbon advises.

Choice: agreed, unchanged.

## Size

From the round-7 input to the round-8 input the pages changed by 6 insertions and 5 deletions in two files
(`git diff --no-index --shortstat`), from 886 to 887 lines. The extra line is the sentence that names the two
places. The whole delta is `round8-delta.diff`, given to round 8 as context.
