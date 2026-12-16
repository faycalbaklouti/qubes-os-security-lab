# Responses, RESUBMIT-V3-core-admin-5-PR-1026-body round 1 (prose, cut-only)

Author: Claude Opus 5.5. Result clean. Every cut taken. The round-2 input, PR-1026/body-r2.md, is
cut-body-r1.md with these changes:

- Deleted "For example, a new installation may have different template names.": after the cut it no longer said
  what it is an example of, and the reader skimmed it (answer 6). A removal.
- "Only the policy commit cherry-picks onto `release4.3`: its test helper doesn't pass restore options." became
  "4.3 is affected. Only the policy commit cherry-picks onto `release4.3`, whose test helper doesn't pass
  restore options.": "its" pointed at the policy commit; restored the fact that 4.3 is affected (repository
  guide section 4).
- Removed two leading spaces left by deleted sentences (formatting).
- Testing fold cut from seven sentences to five, the 15 Dec limit: merged the setup with the proof link,
  folded the integration test's results into the before and after sentences, kept the normal-use checks, the
  refused reads, the main-only coverage and the unfinished test_000. No new fact.
- Title: no cut; final title is title.txt of this round.
- Reader answer 7 (wants --skip-broken and the disposable case): both are in the testing fold.
Round 2 runs on body-r2.md because the fold changed after this round.
