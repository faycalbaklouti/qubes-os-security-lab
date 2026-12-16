# Responses to patch round 2 (RESUBMIT-V3-core-admin-3-PR-1006-patch), critic GPT 6.3 Astra

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3). Shortstat against main fb2b66d8 before this round: +301 -19 (tree 892a74ac); after it: see round 3's context. Production code: +5 lines (the maximum taken when first read, the notify in the request handler, and a comment).

## Blocking

1. A small raise is lost when no balance has run since qmemmand started. Accepted, fixed in the owner. `refresh_mem_actual()` reads every domain's maximum, and it now records the first value it reads as `balanced_max`. Each balance that sets the target updates that value, as before. `test_003` now starts with both qubes at their 2000 MiB maximum, so the first balance changes nothing (the critic's case). It then raises one maximum to 2064 MiB and asserts the 2064 MiB target, then raises it to 2128 MiB one second later and asserts that target too. Both cases pass on main. Removing the new initialisation fails `test_003`.
2. The worker test left a thread behind. Accepted: the test now runs `deferred_balance_loop()` synchronously, in the test's thread. It patches `DEFERRED_BALANCE` with a mock whose `wait()` records the balance count and sets the next deadline, and raises `StopIteration` on the third wait to end the loop. No thread is started, and no shutdown mechanism was added to the production code. The test asserts that the loop waits with no timeout, which means nothing is due, after a failed Xen query and after an unknown domain, and that it balances once on the third round.
3. The low-memory test missed the pressure exemption. Accepted: `test_000` uses the critic's fixture, six qubes using 2000 MiB each, with free memory going from 150 to 235 MiB, and asserts six target writes at once. A mutation that drops `total_available_mem > 0` from the postponement now fails `test_000`.
4. The reservation claim. Accepted: the commit message now says "Schedule a balance when an unclaimed reboot reservation expires". The end-to-end check runs on test-only builds that fix main's `save_mem()` on both sides, and the proof page says so. The `save_mem()` defect stays out of this PR as a tracker note.

## Non-blocking

- `balance()` return annotation: fixed to `list`. `test_250`'s comment now names `mem_info()`.
- The 5 s and 300 MiB constants: kept from the PR as reviewed. The end-to-end run measures the trade-off: the count windows, a raise followed by fast growth with swap reset before each trial, and starts near the memory limit.
- The worker comment and failure behaviour. Kept the bare `except` with its pylint comment, because that is this file's pattern: every handler in `qmemmand.py` uses it, four times on main. A failed query drops the due balance until the next event, and the next meminfo update brings one. Taken: the socket paths. `do_balloon()` and `do_balloon_dom()` call `release_unclaimed_mem()`, which can set a deadline, so the request handler now notifies the condition before it releases `GLOBAL_LOCK`.
- The availability file: the critic is right that `test_010` skips twice with unchanged inputs. The write is kept anyway, for the reasons in round 1: one atomic write per skipped meminfo update, and main writes after each of its far more frequent balances.
- `sys.modules` mocks: taken. The mocks are inserted only for the imports of `systemstate` and `qmemmand`, and the Xen entries are deleted right after. Only those keys are removed, so the qmemman modules stay importable for `mock.patch("qubes.qmemman.systemstate.time")`.
- `test_012` now runs the postponed balance at 1005 s and asserts that 1014 s becomes the next deadline before it checks the expiry. `test_001` and `test_002` assert the target of the qube that grew or reported for the first time.
- Commit message wording: taken for commits 1 to 3, except that the subject and the 4.3/s figure stay. The figure is the one number from the issue log.
