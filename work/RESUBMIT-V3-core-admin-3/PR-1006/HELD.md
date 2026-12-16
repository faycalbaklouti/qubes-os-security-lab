# QubesOS/qubes-core-admin#1006: held after the third patch round

Lane RESUBMIT-V3-core-admin-3, Claude Opus 5.5 (`anthropic/claude-opus-5-5`, this session's model for every step), 16 Dec 2026, 06:20-07:40 UTC. Nothing was pushed, posted or queued.

## Why it is held

The brief stops a PR whose council still blocks after round 3, and the patch council did:

| Round | Critic | Tree | Result | Blocking points |
|---|---|---|---|---|
| patch 1 | GPT 6.3 Astra | 009dba5b | blocking, 3 | worker dies on a failed Xen query; small raise lost below the threshold; reservation scheduling (rejected with evidence) |
| patch 2 | GPT 6.3 Astra | 892a74ac | blocking, 4 | small raise lost when no balance ran since startup; worker test leaves a thread; pressure test misses the exemption; reservation wording |
| patch 3 | GPT 6.3 Astra | 462a9d0c | blocking, 1 | a small maxmem decrease leaves a qube above its new maximum |
| shape 2 | GPT 6.3 Astra | 462a9d0c | shrink, 1 | remove the reservation deadline (nothing on main can set a reservation) |

Every point was answered in the round's RESPONSES.md (COUNCIL/RESUBMIT-V3-core-admin-3-PR-1006-patch/round-1..3, COUNCIL/RESUBMIT-V3-core-admin-3-PR-1006-shape/round-2).

## What the next lane gets

The tree prepared after the last two rounds is `refs/held/1006` in this lane's clone (bundle `PR-1006/held-1006.bundle`, needs main fb2b66d8), tree `9a8323dc67170ac6dca81f01ca51a23a6e1c699f`. No council round has seen it.

| Commit | What |
|---|---|
| 6f2210d7 | tests: check when qmemman balances at once (pass on main) |
| df4598b0 | Do not rebalance surplus memory on every meminfo update (and `test_250`'s call of the new `balance()` signature) |
| 7f575eee | tests: check that qmemman postpones surplus balances |

`git diff --shortstat` against main: the PR head 8b194aea had +222 -21 outside tests and +996 test lines; the held rebase 1f3fc017 had 266 changed non-test lines and 785 test code lines; this tree has +279 -21 in all, 127 changed lines outside tests, and 126 test code lines for 72 non-test code lines (style-check `--kind shape`: 0 failures; WARN size, WARN same-stmt for the file's bare-except pattern, WARN old-tests for `test_250`'s call and comment).

The design, against the plan round's requirements:
- One `mem_info()` result: `algo.balance()` takes it, and `do_balance()` uses it for the balance, the significance rule and the avail-mem file of a skipped balance.
- The significance rule keeps main's formula under memory pressure. With enough memory it counts the net target change instead of the distance of Xen free memory from `XEN_FREE_MEM_LEFT`, which never reaches zero when qubes are capped.
- In the same loop: a new domain or a changed maxmem balances at once (`dom.mem_max != dom.balanced_max`). Growth by more than 300 MiB with a higher target skips the delay. Any other significant surplus balance waits until 5 s after the last balance.
- qmemmand: one daemon thread waits on a `Condition` bound to `GLOBAL_LOCK`. It clears the due time before acting, and leaves the balance to XSWatcher while a requested domain isn't added yet (QubesOS/qubes-issues#1389). Both watcher paths notify it.

Tests and mutations (pytest `qubes/tests/qmemman.py` in the CI container, all on tree 9a8323dc): 14 passed. Main's production code with these tests fails `test_010`, `test_011` and `TC_20.test_000` and passes the rest. Mutations: dropping the changed-maximum check fails six tests; testing only a missing snapshot fails `test_003`; the growth rule fails `test_001`; the pressure condition fails `test_000`; the postponement fails `test_011`. Per-commit CI: see the table in SUMMARY.md.

## Open for the next lane

1. A patch round, then the shape round, on tree 9a8323dc (new council items; this lane's patch item is out of rounds).
2. The open non-blocking points: the worker test hangs instead of failing if the loop's clear of the due time is removed; a changed maximum now forces a balance under memory pressure too; `except Exception` against the file's bare-except pattern.
3. The end-to-end run, on a KSM-free bare-metal host with `/root/e2e/LOCK`. `e2e1006/` in this lane (staged on perf2bm as `/root/e2e/RV3CA3-1006/` with `run5.sh`, `setup.sh`, `cleanup.sh` and the libvirt packages) has everything except branch RPMs of the final tree; `build1006b.sh` builds them. The planned measures are four 240 s count windows (main, branch, main, branch) under the same churn, raise-then-grow trials with swap reset, starts at 85% and 130% of `qmemman-avail-mem`, scaled memory pressure, and the 3000 MiB growth check. The reservation checks are dropped with the shape cut.
4. A tracker note for main's `save_mem()` defect, which compares an int domid with a str domid and indexes a list as a dict. Once someone fixes it, releasing an unclaimed reservation needs a scheduled balance on an idle host, because this PR makes balances rarer. The PR body must say so.

## What ran on perf2bm, and the cleanup

perf3bm's lock had been held for 8 h by another lane's hold loop, so the run went to perf2bm. That host is bare metal too, Qubes OS 4.3.2, Xen 4.19.6, KSM off (`/sys/kernel/mm/ksm/run` = 0), boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da.

The run started at 07:01 UTC on the tree of patch round 1, and the lane stopped it at 07:07 UTC during its first count window, once round 2 changed the code. No measurement from it is used; its log is `run5-stopped-stale-tree.log` there. The exit trap put back the signed `qubes-core-dom0-4.3.53-1.fc41` and the stock libvirt 10.5.0-3, with `rpm -V` the same as before the swap (3 pre-existing lines). `cleanup.sh` removed the nine throwaway qubes `e2e-rv3ca3-1006-*` at 07:17 UTC (0 left). Every step is in `/root/e2e/SWAP.log`.
