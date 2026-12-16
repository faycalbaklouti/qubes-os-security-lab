# Round 1 (plan) answers, RESUBMIT-V3-core-qrexec-2-PR-263

Critic: GPT 6.3 Astra (`openai/gpt-6.3-astra`), the only valid critique. Author: Claude Opus 5.5.

## Blocking

1. Verification wording in the security grounds. Accepted. FACTS.md gives the grounds as the observed effect ("the file reached the RemoteVM the caller named, while dom0 logged the one the user picked") and puts the release, packages and environment in the testing fold only.
2. The trace fold holds only `RESULT:` lines. Accepted in part. The decisive lines are the ones that show where the call went: the command, the relay's `executed:` line and where the file landed, for the official packages, the patched ones and the official ones again. Rejected in part: separate folds for regression and unit runs. The 15 Dec rule for this rework says the testing fold holds three to five sentences and "at most the decisive verbatim lines", with the full logs on the proof page; regression and unit results are one sentence each there.
3. The fix-only commit was unverified. Fixed: `xvfb-run ./run-tests` on the fix-only commit 341a686: 404 passed (logs/r263-c1-suite.log); on the tests commit: 406 passed (r263-c2-suite.log); black and pylint as CI runs them: clean on both (r263-c1-lint.log, r263-c2-lint.log). Three arms on the split: main plus the tests commit fails both new tests (r263-arm1-pytest.log); the full branch passes them (in r263-c2-suite.log); reverting the fix from the final tree gives the same tree as main plus the tests, so the third arm is the first.
4. Limits missing from the summary. Accepted: FACTS.md places in the testing fold that the live runs used the `release4.3` form of the one-line change on 4.3.15, that one system played both the calling and the remote side, and that `main` itself has unit tests and lint only. Rejected: the Fedora 45 container's 47 GTK prompt failures, which happen on `main` too and come from the container (no sandboxed icon loader); they stay on the proof page with the earlier socket-test flake and its 30 clean repeats.
5. The old proof page doesn't cover the new commits. Accepted: a new proof folder, `proof-for-publish/QubesOS__qubes-core-qrexec__263-v3/`, holds the per-commit test and lint logs of this split and links the 14 Dec live record (tracker d0b48fd4), which tested the same final tree's change. The per-step model table is added to that page by the pipeline from the queue item's `models` field, as the 15 Dec rules say; this lane writes no model list on it.

## Non-blocking

- Keep the one-line change and both tests: agreed, unchanged.
- Shape review on the identical tree: the final tree is ce404c67, the tree of the 14 Dec shape round; the shape round of this lane runs on it again, as the brief asks for every PR.
- Second commit subject: accepted, `tests: cover RemoteVM prompt selection and UUID redirects` (57 characters). The `Fixes` line stays in the fix commit.
- Lead with the effect, keep `[sec:mid]`, regenerate the body: FACTS.md follows these; the body is written by prose_writer.py from FACTS.md and the final diff.
- Reason for rejecting B (expected-failure commit): corrected in PLAN.md: the cost is the temporary annotation and a second edit of the test, not that the commit can't pass.
