# Responses, RESUBMIT-CODE-core-admin-linux-250 round 1 (plan)

Author: Claude Opus 5.5. Critics: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 (all valid; RESULT blocking, 12 points).
`git diff --shortstat` against main 2532b67: before this round (c8d3742 rebased, tree 1545f026) 4 files, 177+/54-;
after (new250 e07aaa1, tree d2f5b6ba) 4 files, 162+/53-. The diff shrank; nothing was added.

## GPT 6.3 Astra

1. Blocking, rebase invalidates the live proof. Accepted. A new live run on bare-metal Qubes OS 4.3.2 (KSM off) uses
   RPMs built from main 2532b67 and from the new head, the same two-template workload as the old proof, terminal bars,
   the 25/50/75/100 regression, and checks that both templates are shut down after each run (2532b67 rewrote that
   shutdown). Because 2532b67 imports `qubesadmin.utils.shutdown`, which python3-qubesadmin 4.3.36 lacks,
   core-admin-client main is put on `PYTHONPATH` in both arms, so the arms differ only by this PR. Recorded in the proof.
2. Blocking, counts don't prove identity. Accepted. `git range-diff a2ff2c3..c8d3742 2532b67..e07aaa1` is in
   `work/range-diff.txt`: commit 2's code is identical line for line, commit 1's code changed (helper inlined, see
   Opus 5.5 point 3), both messages were reworded. The shape round records tree d2f5b6ba; the judge checks identity
   and signatures.
3. Blocking, third arm and intermediate commit. Accepted and done (`work/logs/ci-checks-2.log`, aws3, CI image):
   main 45 passed; new head 50 passed; first commit alone 47 passed; black, pylint 10.00/10 and mypy clean on each;
   the new tests on main's code, which is also the head with both code files reverted, 5 failed.
4. Blocking, permission under the 14 Dec stop. Accepted as the judge's decision, stated in the queue item: the stop on
   new non-security submissions; ben's steer to fix submitted PRs before opening new ones
   (http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06014.html); #250 relates to the user-reported
   QubesOS/qubes-issues#10473 (P: major, updater GUI killed by OOM). If the judge reads the stop as covering
   revisions, the branch stays unpublished.
5. Non-blocking points: parsing stays in `QubeConnection._collect_stderr()` and printing in `SimpleTerminalBar`; the
   one-caller helper is gone (C3.2); ben's wrappers are untouched; two commits, no trailers, issue line kept in the
   bare form. Phrasing points apply to this internal plan only and were folded into the decision below.

## Gemini 4 Neon

1. Blocking, shape check and WARNs. Accepted. `style-check --kind shape` on the new head (`work/style-checks.txt`):
   size 65 (C3.1: commit 1 is 8+/9-; commit 2 is 20+/28-, mostly the removal of TerminalMultiBar and its plumbing);
   test-ratio 85/22 = 3.9, a WARN under 120 test lines (the tests stayed the same while the code shrank when the
   helper went; one test per behaviour the messages name); same-stmt `FormatedLine(self.qube.name, "err", line)`:
   3 places on base, 3 on head, no new copy; old-tests 16 lines: the `TerminalMultiBar.print` mock and its parameter
   in 8 tests, which can't stay once the class is gone. `_parse_progress()` was inlined.
2. Blocking, must-keep-working list and live re-proof. Accepted; see GPT point 1. List: `--just-print-progress` (the
   GUI feed), terminal bars (tqdm), normal progress, two templates at once, both shut down after the run. Not run
   live: the dom0 path (qubes-dom0-update calling the bar's `reset()`), covered by `test_reset_bar_starts_at_first_value`.
3. Blocking, commit messages. Accepted: bare `QubesOS/qubes-issues#10473`; present tense; at most two identifiers per
   sentence; no semicolon; the formula replaced by "grows with the square of the number of qubes"; long sentences
   split. The S11 warnings are the option name `--just-print-progress`, not a dash. Both bodies are still above the
   repository's p90 of 8 prose lines (11 and 18): each states the user-visible failure, and commit 2 the one
   behaviour change a reviewer would ask about (when the total bar moves) and why `int()` is safe.
4. Blocking, PR body regeneration. Accepted as a gate in the queue item: the live body is stale (base a2ff2c3, lab
   qube names in the folds, two offers, the #212/#213 paragraph, no `Models used:` line). FACTS.md is written after
   the shape round for the prose step, and the push waits for that body.
5. Blocking, owner-note error and checks. Accepted: 2532b67 changes `QubeConnection.__exit__()`, not `close()`;
   PLAN.md is fixed. Three arms and the comparison with main: GPT point 3.
6. Non-blocking: why one PR (DECISION.md: commit 2's `int()` relies on commit 1, and splitting would open a new
   non-security PR); the shared setup of the two bar tests appears twice, below the limit of three (C3.7), kept;
   links added in DECISION.md; per-commit pass done; `guide read:` is in NOTES.md; both commits have the noreply
   author and committer.

## Claude Opus 5.5

1. Blocking, stale PR body. Accepted; see Gemini point 4.
2. Blocking, no live re-proof and the old way breaks on the import. Accepted; see GPT point 1 (core-admin-client
   main on `PYTHONPATH`, shutdown of both templates checked).
3. Blocking, code rules applied only to the messages. Accepted: `_parse_progress()` is gone. Instead of the suggested
   `progress = None` branch, the range check raises `ValueError` inside the existing `try`, so `progress` stays a
   float and the one `except (IndexError, ValueError)` puts the line out as text: qube_connection.py is 8+/9-
   instead of 23+/10-. WARN sentences: Gemini point 1.
4. Non-blocking points: D0 targets in both messages done as suggested; third arm done; the real reason for the
   rebase (a force-push is needed for the trailers anyway, and it lets CI test the PR on 2532b67) is in DECISION.md;
   the `[perf:low]` versus `[bug:low]` question goes to the priority judge through FACTS.md; the stop: see GPT
   point 4; queue checks rows added.
