# Round 1 (plan) answers, RESUBMIT-V3-core-qrexec-2-PR-257

Critic: GPT 6.3 Astra (`openai/gpt-6.3-astra`). Author: Claude Opus 5.5.

## Blocking

1. The fallback breaks the documented minimum. Rejected as a reason to hold the revision, recorded as a decision for the orchestrator. The PR doesn't break the contract silently: it changes the manpage and the usage line with the code, so the new meaning is written where a caller reads it. Whether `--buffer-size` should stay strict is the maintainers' call. The body states the behaviour change plainly and asks it as a direct question. The brief for this lane is to bring every listed PR to the current standard; withdrawing one of our open PRs is a public decision that it doesn't give this lane. The withdrawal recommendation (this critic's and the 15 Dec rework lane's) goes into SUMMARY.md for the orchestrator.
2. No user report or caller. Acknowledged; same handling as point 1. The PR is open and a maintainer deferred it with `Low priority` instead of closing it. The tag stays `[bug:low]` as judged before; the critic's `feat` reading is recorded for the orchestrator.
3. The retry covers every initialization failure. Rejected. `libvchan_server_init()` returns NULL with no reason on both backends, so the client can't tell grant exhaustion from other failures. The retry is one more attempt at the default size, the size every call without `--buffer-size` uses. A failure unrelated to the size fails again and ends with the same "Data vchan connection failed" as today. Two of the three tests cover exactly that: the retry failing too, and no retry at the default size.
4. The trace fold. Accepted in part, as for #263: the decisive lines (the command and the exit and error lines of both runs) go in one fold below three to five sentences; the regression check and the unit results are one sentence each, with the full logs on the proof page (15 Dec rule: "at most the decisive verbatim lines").
5. Tree vs release. Accepted. The PR's base is 662cbf08 and its non-test changes are in `handle_data_client()`, `qrexec-client-vm.c` and the manpage. Those are identical on v4.3.15 and 662cbf08; v4.3.15 differs only in `handle_new_process_common()` and `handle_new_process()`, which the PR doesn't touch. The 12 Dec live run applied the PR commit to v4.3.15 with the same `git patch-id`. The split keeps the tree (old and new tree hashes in the queue item), so that run still describes the code that ships.

## Non-blocking

- Placement in `handle_data_client()`, one bounded retry: kept.
- Keep all three tests and both documentation changes: kept.
- The two resource-limit setups: kept. They are three lines each with different limits; a shared factory would save one line and add an indirection. The `preexec_fn` parameter follows `start_client()`'s existing `stdio` parameter.
- Commit split: the fix with its documentation, then the tests; the tool trailer removed.
- No rebase: kept on 662cbf08 (the one commit since only changes CI files; the PR is mergeable).
- Wording points (concurrency in the first sentence, configuration numbers in the fold, "The client retries once"): for FACTS.md.
