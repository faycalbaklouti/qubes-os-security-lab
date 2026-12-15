BLOCKING:
- The patched packages have not been tested end to end yet | The plan says the lab run for commit 2 alone (`pr1024a`) and for both commits (`pr1024`) "goes into FACTS.md before the item is queued". The lane has built both RPMs (`e2e-1024/build-pr1024a`, `build-pr1024`), but it has no run logs and no FACTS.md. The only evidence is the stock run (S3, K1). Commit 3 is in this PR only because of the live S3 hang, so we still need to see S3 hang with commit 2 alone and end with commit 3. The K2-K4 regression checks (the `/dev/full` dom0 error, normal backup to a qube and to dom0 with `--verify-only`) were never recorded either. AGENTS.md rule 6a and C4.4 ask for this before anything is pushed. | Run S1-S3 and K1-K4 on stock, on `pr1024a` and on `pr1024`, each with its boot_id and the version of each package. Record the results in FACTS.md, then queue the item.
- The `tests:` commit is split off from the fix with no maintainer asking for it here | Commit 1 passes on its own: I ran `pytest qubes/tests/backup.py -k TC_20` and got 6 passed. AGENTS.md rule 5 says to split baseline-passing tests into a first commit "only when a maintainer asks", and C4.7 says the same. Ben's request on [#1006](https://github.com/QubesOS/qubes-core-admin/pull/1006) was about that PR's large test suite, not this one. Commit 1 here is only one test, a helper and the `wait_for` limit. test_030 also guards exactly the behaviour that commit 2 has to keep (the target error replaces `CancelledError`). | Squash commit 1 into commit 2, keeping commit 2's subject and its `Fixes` line. That leaves two commits, one per hang: about 73% of merged PRs here are one commit and p90 is 3, per the repository guide, section 5.

NON-BLOCKING:
- The code comment in commit 2 splices two sentences with a comma (S-check, comma splice): "don't wait for it here, it exits only on EOF, after its stdin is closed." | Replace it with: `# The await on vmproc_task in the finally block does the same for the target. Don't wait for it here: it exits only on EOF, after the finally block closes its stdin.`
- The commit 2 body has a heavy noun phrase (S2): "waits for the qubes.Backup service of the target before it closes the stdin of that service" | Replace it with: "waits for the target's qubes.Backup service before it closes that service's stdin".
- The commit 3 body has a long first sentence (S6) and a nominalization (W): "A backup never ends when writing it fails while the queue of chunks to send is full: the target qube fails, or a local file can't be written (for example out of disk space)." and "the put of QUEUE_ERROR" | Replace with: "A backup never ends when writing it fails while the queue of chunks is full. That happens when the target qube fails or when dom0 can't write a local file (for example out of disk space). send_task is gone then, so putting QUEUE_ERROR into the full queue never returns."
- The commit 1 subject and body lose their purpose once squashed, and "Let a command stand in for the qubes.Backup service of the target" is roundabout (W). | After the squash, add one sentence to the commit 2 body instead: "The tests run a local command in place of the target's qubes.Backup service and limit each backup to 10 seconds."
- `style-check --kind shape` warns about `old-tests`: 2 existing test lines change (the `TC_20_BackupTarget` docstring and `run_backup()`). | Give the reason in one sentence in the lane note: the limit turns a hang into a failing test instead of a stalled CI job.
- The `backup:` prefix gets a WARN from the checker. | Ignore it. The history of `qubes/backup.py` on main uses it, including Marek's "backup: fix handling early backup cancel". Record that sentence for the WARN.
- The two-line guard leaves one ordering unfixed: a source error first, then the target dies while the put waits (TRACKER-NOTE 1). | Keep it out of this PR. The current head's `asyncio.wait` form handled that ordering, but at the cost of a pending put task and tests that rely on sleeps. Maintainers would choose the smaller guard here (#999, guide section 8). The PR description should not say this ordering is fixed.
- test_040 covers the dom0 `/dev/full` path, but only the target-qube path was seen live. | Keep it as is: the guard does not depend on the path, and the local variant is deterministic. Say in FACTS.md that the target-qube path is covered by the live S3 run, not by a unit test.

Test arms I ran from this tree with `pytest qubes/tests/backup.py -k TC_20`:

| Code | Tests that fail |
|---|---|
| Base with the final tests | test_031, test_032, test_040 |
| Commit 2 | test_040 |
| Commit 3 alone on the base | test_031, test_032 |
| Commit 3 | none (9 passed) |

So each fix has its own failing test, and the tests contain no fixed sleeps.

CHOICE: Two commits: the reported hang with its tests (test_030 to test_032), then the two-line full-queue guard with test_040. These are two separate changes, and the second one was reproduced live on the stock package (S3), so it is not a code-analysis-only find. The removal in commit 2 keeps the behaviour of Marek's 5e6ba4ff line, because the `finally` block still awaits `vmproc_task` after closing stdin. The guard is a better fit for this repository than the `asyncio.wait` form, which is larger and leaves a pending task.

VERDICT: blocks submission
