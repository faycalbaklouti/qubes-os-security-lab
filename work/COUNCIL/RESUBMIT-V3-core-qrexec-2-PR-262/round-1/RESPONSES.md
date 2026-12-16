# Round 1 (plan) answers, RESUBMIT-V3-core-qrexec-2-PR-262

Critic: Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`); GPT 6.3 Astra failed first (empty answer in 10 s, while the host was out of inotify instances, see NOTES.md). Author: Claude Opus 5.5.

## Blocking

1. The text plan was incomplete. Accepted. FACTS.md places every element: visible what and why (the failure first, no code names in sentence 1, the precondition, cause, change and the mode part left out), the bold Testing and verification fold, one plain fold with the decisive lines, then `Fixes` and the disclosure sentence written by this lane. Title: the new fix subject plus the tag, `Check the rule in policy.RegisterArgument before writing it [bug:mid]` (title_file). Commit messages: written (PR-262/commit-fix-msg.txt, commit-tests-msg.txt), style-checked.
2. `Fixes` vs the mode part. Fixed by dropping the contradictory sentence, keeping `Fixes`. The mode part has no visible effect: the 12 Dec live run on Qubes OS 4.3.2 showed the stock file `0600 user:user`, readable by its owner, the dom0 user that runs the policy tools, and by root, which runs the policy daemon (tracker proofs/QubesOS__qubes-core-qrexec__262/README.md). The issue's "root-only" reading was wrong. So the remaining half is not a bug and the issue can close with this fix; the body says in one clause why the mode is left out. Correcting the issue text itself is noted for the orchestrator in TRACKER-NOTES.md.
3. Isolation of the test and the live wrapper. Fixed. The test helper redirects the script's `POLICYPATH` and `POLICY_FILE` and the parser's `POLICYPATH` and `RUNTIME_POLICY_PATH` to temporary directories, replaces `logging.basicConfig`, sets the three qrexec variables and stdin with `mock.patch`, loads the script as a fresh module that is not added to `sys.modules`, and skips when the script isn't in the tree (installed test copies). `FilePolicy()` in the script stays as it is. The live wrapper redirects both policy paths too.

## Non-blocking

- Empty service name: accepted, the invalid-service test is parametrized with `u2f.Authenticate+x` and `""`; both write a line that fails to parse on `main`.
- Log assertion: accepted, the test checks that "argument failed" is logged (#210 precedent).
- Pre-populated file: rejected for the unit test; the script opens the file in append mode, so "not created" already shows nothing was written. The live run does check that an existing valid file stays unchanged and loadable after a refused call.
- Parse back the written file: rejected; the test compares the exact line.
- "The documented rule": accepted; FACTS.md says the rules in use name one service (the U2F proxy's `+u2f.Authenticate`), and the script's docstring shows `+example.Perform` as the example.
- `lineno`: kept `None`. The refused line is never written, so it has no line number; the log keeps the file name and the parser's reason. No count of rules is used.
- Style of the new lines: they follow the script (single quotes, `%` logging, `die()`); untouched lines stay.
- D0 points on PLAN.md: noted for FACTS.md; PLAN.md is internal.
- Results so far: fix-only commit 728d92a 404 passed, both commits 407 passed, lint clean on both; on `main` plus the tests the two invalid cases fail and the valid one passes; the fix reverted from the final tree gives the same tree as `main` plus the tests.
