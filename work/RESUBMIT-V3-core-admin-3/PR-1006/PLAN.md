# Plan: QubesOS/qubes-core-admin#1006 brought to the 15 Dec standards

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3), 16 Dec 2026.

## Problem

qmemmand runs a full balance on every meminfo update a qube sends, while holding its global lock, and rewrites `memory/target` of every running qube each time. With memory to spare and a few qubes whose use moves, that is several balances per second (QubesOS/qubes-issues#11121 log: 4.3/s); on main, four idle test qubes still caused 762 and 770 balances per 240 s that set no new target (REBASE-1006 proof, bare metal, KSM off). The PR (head 8b194aea, two commits, conflicts with main since 7b50ef36 and 4db39d6c) rate-limits surplus-only balances to one per 5 s. The held rebase (REBASE-1006: d5ecd3e8 + 556875ea on main e4f81ba1, tree 1f3fc017; main hasn't touched qmemman since) got shape verdict "shrink" in this lane (COUNCIL/RESUBMIT-V3-core-admin-3-PR-1006-shape round 1, 5 blocking points), and style-check fails it on test-ratio (785 test code lines for 151 non-test lines, 5.2).

## Triage of the shape round (C3.8)

1. Reservation expiry in the timer (critic: remove it). Rejected as proposed: on the built package without it, an unclaimed reboot reservation on an idle host was still held about 75 s later, because the PR stops the balance loop that used to release it (REBASE-1006 run3; with the timer, released 15.0 s after the save in 3 of 3 runs, run4). That is a (b) branch with a reproduced failure. But the critic's defect is real and gets fixed in the owner: a timer armed for a later reservation expiry is not moved earlier when a surplus balance is postponed, so that balance can wait for the reservation instead of 5 s. `schedule_deferred_balance()` re-arms when the due time moves earlier.
2. The urgency check runs twice. (a) Fixed in the owner: `do_balance()` decides urgency once; the significance check measures size only.
3. `mem_info()` computed three times for a postponed request. (a) `do_balance()` computes the available memory once and passes it to the postponement check and the file update.
4. The request handler's `got_memory` and the extra flag clearing change the domain refresh rule beyond the bug. (a) Back to main's `got_lock` rule and main's single clearing point; the timer already waits only while Xen has a domain qmemman doesn't know.
5. Tests: (a) one test per behaviour the commit message names, in one test class with one small Xen fake; no mock-only timer class, no tests of private guards or snapshots, no duplicate maxmem case; within 3 test lines per non-test line.

Non-blocking points taken: drop the `OSError` catch in the file update (main has none; callers log); keep qmemman's policy in `SystemState` and the timer in the daemon.

## Code: options

A. The rebased code with the five fixes above, and without the raised-maxmem bypass (`is_balance_req_for_raised_max()`, `last_balance_max`): a maxmem raised on a running qube then reaches it in the next balance, at most 5 s later, as memory freed by a shutdown already does. Smaller code and about seven fewer tests.
B. A, keeping the raised-maxmem bypass (the earlier lanes kept immediate balancing for `qvm-prefs maxmem` on a running qube).
C. Keep the rebased code and only cut tests. Leaves blocking points 1 to 4.

Choice: A. The maintainers' review asks for less machinery (#999: "excessive micro-optimization"; ben on #1006 asked "When does this happen?" about a special case), and a 5 s delay for a rare admin action is the same trade-off the PR already makes for freed memory. B stays open if a reviewer asks.

## Commits

ben-grande asked on 10 Dec for "one for the tests before your change" and "one for the changes you made, including relevant tests" (https://github.com/QubesOS/qubes-core-admin/pull/1006#issuecomment-7596718178). The maintainer's explicit request for this PR wins over our general rule of tests in their own commit, so: commit 1 adds the tests of existing behaviour that pass on main; commit 2 is the change with the tests that need it. Every commit passes the repository's tests.

## Proof

The production code changes, so the KSM-free bare-metal measurement and the regression checks (qube start under memory pressure, release of an unclaimed reservation, pressure without an OOM kill) run again: stock, patched, stock again, with the REBASE-1006 scripts. perf3bm runs about 30 qubes of other lanes now, and swapping qmemman there disturbs them and the counts, so the run waits for a quiet window; until then the item is held with that reason.

## Text

A body from prose_writer.py after the shape round says ship, and a short reply to ben-grande (prose_writer.py `--kind reply`): the commits are split as he asked, and the code is smaller. Title unchanged (`qmemman: do not re-balance surplus on every meminfo update [perf:mid]`).

## Decision after plan round 1

Round 1 (GPT 6.3 Astra) blocked on six points, answered in round-1/RESPONSES.md, all accepted: option B (keep the raised-maximum rule, which guards a measured regression), a timer fix with a test that observes the earlier balance, one `mem_info()` result shared by `algo.balance()` and `do_balance()`, the existing significance rule kept under memory pressure unless a failing case justifies a change, three commits (tests of existing behaviour, the change, the regression tests), and no new reply. That is a redesign of qmemman's change and its tests, followed by a new KSM-free bare-metal measurement including the growth scenario. It is not implemented in this lane (DECISION.md).
