Shape round context for QubesOS/qubes-core-admin#1006 (Claude Opus 5.5, lane RESUBMIT-V3-core-admin-3). This is the exact tree that ships: 462a9d0c5be6c2a5d14ac5352bf8e66651b30ff3 on main fb2b66d8, three commits (2bb7812a tests passing on main, 35163cb7 the change, c4457f8b tests needing it).

Symptom: qmemmand recomputes and sets every qube's target on nearly every meminfo update while holding GLOBAL_LOCK; with memory to spare that is several balances per second (4.3/s in the QubesOS/qubes-issues#11121 log; on a bare-metal Qubes OS 4.3.2 host with four test qubes, main rebalanced 762 and 770 times per 240 s and wrote 3,812 and 3,860 targets, none of which changed a value).

What each production hunk is for:
- algo.balance() takes the mem_info() result, so do_balance() computes it once and uses it for the balance, the significance rule and the avail-mem file of a skipped balance (plan round requirement: one owner of the calculation).
- DomainState.balanced_used / balanced_max: per-domain used and maximum memory at the balance that set its target; balanced_max is first taken when refresh_mem_actual() reads the maximum, so a raise is caught even before any balance (patch round 2).
- is_balance_req_significant(): with enough memory, counts the net target change instead of the distance of Xen free memory from XEN_FREE_MEM_LEFT (that distance never reaches zero when qubes are capped, so every update was significant); in the same single loop it returns True for a raised maximum and decides whether a significant surplus balance may wait (first report, growth > 300 MiB with a higher target); a balance that may wait is postponed until 5 s after the last one. Under memory pressure main's rule is unchanged.
- release_unclaimed_mem() schedules the balance that releases a reservation at its expiry (otherwise nothing calls do_balance() on an idle host once surplus balances are rate-limited; REBASE-1006 run 3 kept an unclaimed reservation about 75 s without it); defer_balance() keeps the earliest due time and is shared by both.
- do_balance(): resets the due time, records last_balance_time, updates the avail-mem file also on a skipped balance (qubesd reads it to decide whether a qube can start, qubes/app.py and dvmtemplate.py), records the per-domain snapshots after mem_set().
- qmemmand: one daemon thread waits on a Condition bound to GLOBAL_LOCK for the due time and calls do_balance(); it leaves the balance to XSWatcher while a memory request's new domain isn't added yet (QubesOS/qubes-issues#1389); the two watcher entry points and the request handler notify it.

Three patch rounds (GPT 6.3 Astra) are in COUNCIL/RESUBMIT-V3-core-admin-3-PR-1006-patch; their answers are below.

# Responses to patch round 1 (RESUBMIT-V3-core-admin-3-PR-1006-patch), critic GPT 6.3 Astra

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3). `git diff --shortstat origin/main`: before this round 5 files, +255 -16 (tree 009dba5b); after it 5 files, +301 -19 (tree 892a74ac). Outside the test file: +118 -18 before, +120 -18 after. The production code grew by 2 lines; the extra test lines are the worker test that point 1 asked for. The `postpone_balance()` method is gone (its checks moved into the existing significance loop).

## Blocking

1. A failed Xen query kills the deferred-balance worker. Accepted, fixed in the owner: `deferred_balance_loop()` clears `deferred_balance_time` before it does anything, and both the unknown-domain check and `do_balance()` now run inside the handler. A failure is logged and the worker waits for the next notify, so it doesn't spin under the lock. The new `TC_20_Qmemmand.test_000_deferred_balance` runs the real loop in a thread with a mocked state. The first Xen query raises `OSError`, the second lists an unknown domain, and the third lets the balance run. Between steps the test takes `GLOBAL_LOCK`, so it acts only while the worker waits; there are no sleeps. The test also covers the XSWatcher handover Ben asked about. A mutation that moves the Xen query out of the handler fails this test.
2. The raised-maximum rule came after the significance threshold. Accepted, fixed in the owner. The check `memset > dom.balanced_max` now sits in the significance loop next to main's below-pref rule, and returns True before the threshold is applied. `test_003` (in the first commit, which passes on main) now raises the maximum from 2500 to 2564 MiB, the critic's case, and asserts the new target of exactly 2564 MiB. A mutation that removes the rule fails this test.
3. Reservation scheduling. Rejected, with evidence. It is not an unrelated fix. It answers a regression this change causes: main releases an unclaimed reservation from `release_unclaimed_mem()` in `do_balance()`, and main reaches `do_balance()` many times per second because its own target writes cause meminfo updates. With surplus balances rate-limited, nothing calls `do_balance()` on an idle host. REBASE-1006 run 3 measured this on the built package with main's `save_mem()` bug patched for the test: the head without the timer still held the reservation about 75 s later, while main released it after 20.7 and 26.4 s idle. The change costs three lines in `release_unclaimed_mem()` plus the 6-line `defer_balance()`, which the postponement uses too. The critic is right that `save_mem()` fails on main (str and int domid, and a list indexed as a dict). That bug predates this PR and stays out of it as its own tracker note. The end-to-end run in this lane exercises the reservation with a test-only build of both main and the branch that fixes those two lines, so the claim rests on a working reservation path. The unit test sets `reserved` directly, as `save_mem()` does.

## Non-blocking

- One pass over the requests. Accepted: the postponement checks (first report, growth, raised maximum) are collected in the significance loop, and `postpone_balance()` is removed.
- Worker tests. Accepted (see blocking 1).
- Permanent Xen mocks in `sys.modules`. Rejected: the mocks go in only when `import xen.lowlevel` fails, which happens only outside dom0. No other unit test imports `xen` (grep over `qubes/tests`, `integ` excluded). The integration tests run in dom0, where the real module loads. A scoped `patch.dict` would also drop `qubes.qmemman.systemstate` from `sys.modules` when it ends, and `mock.patch("qubes.qmemman.systemstate.time")` would then import it again and fail.
- The availability file on skipped balances. Kept: a skipped balance follows a meminfo change, so the value changes too. Main writes the file after every balance, and main balances on nearly every update. That makes no more writes than main, so no cache was added.
- Commit layout and messages. Kept three commits, with the change commit carrying only `test_250`'s signature update. The message wording points are taken: the first-report and growth exceptions are stated apart from the raised maximum, and the XSWatcher sentence now reads "If Xen already lists a new domain, the thread leaves it to XSWatcher". The reservation sentence stays (blocking 3).

The patch round runs again on the new tree, and the shape round follows it.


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

