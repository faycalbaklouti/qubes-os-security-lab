Rate-limits surplus-only memory rebalances in `qmemman` to at most once every 5 seconds, cutting constant re-targeting of every running qube.

`do_balance()` runs on every `memory/meminfo` update while holding `GLOBAL_LOCK`. When the host has free memory to spare, targets are proportional to `pref_mem()`, so small usage changes in one qube shift targets for every qube (4.3 balances/s in the QubesOS/qubes-issues#11121 log).

### Changes

- Commit 1 adds unit tests for existing behavior (significant transfers, domain below `pref_mem()`, low total memory, low Xen free memory, and applying a raised maximum memory in the next balance).
- Commit 2 adds the 5-second rate limit for surplus-only rebalances with a deferred timer in `qmemmand` (skipped when a rebalance gives a qube more than its maximum at the previous balance), fixes `is_balance_req_significant()` to count net memory moved rather than `abs(xenfree - XEN_FREE_MEM_LEFT)`, keeps urgent rebalances and `do_balloon()` immediate, waits for `XSWatcher` to register newly created domains before deferred balances (QubesOS/qubes-issues#1389), and keeps `qmemman-avail-mem` up to date.

### Verification

All 46 tests in `qubes.tests.qmemman` pass (15 on Commit 1, 46 on Commit 2). On a bare-metal Qubes 4.3.2 host (32 GiB RAM, 10 qubes, 3 cycling 85 MiB every 2 s over 240 s windows; [raw logs](https://github.com/faycalbaklouti/qubes-os-performance-review/blob/c233182a59e0bd79dc2979fceb0cf6233b946b89/bare-metal/qmemman/RESULTS.md)):

| Metric (per 240 s window) | Stock (4 runs) | With PR (2 runs) |
|---|---|---|
| Rebalances | 1,203-1,283 | 49 |
| `memory/target` writes | 13,225-14,108 | 539 |

A second bare-metal run installed the whole `main` qubes-core-dom0 as RPMs, merge base `e27c86b6` and this head `8b194aea` alternating, with three qubes allocating and freeing 85 MiB every second: 1902 and 1803 rebalances per 240 s on main, 85 and 22 with this PR, no tracebacks ([record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8cedad9f84e5bbecbb16cab4f4fdcec4d35ba48e/proofs/QubesOS__qubes-core-admin__1006/README.md)).

Trade-offs: memory freed by a shutdown waits up to 5 s for the next surplus rebalance instead of being redistributed immediately. Raising `maxmem` of a running qube is applied by the next balance, which isn't postponed, but qmemman only balances on a `memory/meminfo` update (on main too; nothing watches `memory/hotplug-max`). On main, the re-targeting itself makes qubes post about 16 updates/s even when they're idle, so one comes within 0.1 s. With this PR only real usage changes post updates, so the raise waited 0.2-0.7 s for one in 5 traced raises, and up to 2.5 s when updates were rarer (table below). Not tested on laptops, suspend or PCI qubes.

| Raise 2000 -> 4000 MiB, time to new target | main | this PR |
|---|---|---|
| 3 qubes cycling 85 MiB/s (4 raises each) | 0.38-0.84 s | 0.64-0.84 s (1.99 s while another qube started) |
| other qubes idle (4 raises each) | 0.38-0.43 s | 0.57-1.06 s (1.31 and 2.40 s while another qube started) |
| first record (timed from the `qvm-prefs` call), 2 raises each | 0.32-0.39 s | 2.28-2.49 s (0.1-1.1 updates/s) |

In every traced raise with this PR, the first balance after the raise applied the new maximum ([trace](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/88443f992c00b8c7893198cedc721d467d31629e/proofs/QubesOS__qubes-core-admin__1006-maxmem-latency/README.md)). A watch on `memory/hotplug-max` would remove the wait on main as well; I left it out to keep this PR to one change.

<details><summary>Additional test scenarios and R4.3 notes</summary>

- Growing a qube by 3 GiB at 1 GiB/s raised its target to `maxmem` in 0.2-0.5 s without swapping (6/6 runs; stock swapped in 5/6).
- Replaying the #11121 log dropped rebalances from 337 to 17 and `GLOBAL_LOCK` hold time from 82% to 13% (max wait 602 -> 799 ms).
- With memory made short on the same host (holding qubes left about 3, 2 or 0.2 GiB, then one qube grew), both versions ran the low-memory path in every growth and left the qube equally short.
- Raising a running qube's maximum just as it starts to grow fast (16 repeats per version): without the raised-maximum rule the rate limit delays the new target to 0.8-0.9 s after the raise, and the qube fell below its reported use in 16 of 16 repeats, by 106-307 MiB. With the rule the target came after 0.5-0.7 s and the qube fell below its use once, by 58 MiB. Stock took 0.3-0.8 s and did so twice, by 29 and 56 MiB. The host ran an earlier form of the rule that makes the same decision in every recorded state; this PR's exact code was not run there ([results](https://github.com/faycalbaklouti/qubes-os-performance-review/blob/c233182a59e0bd79dc2979fceb0cf6233b946b89/bare-metal/qmemman/s3b-rerun/RESULTS.md)).
- Overcommitted 8 GiB / 5-qube simulation showed the PR up to 15 MiB short for up to 0.6 s longer than stock.
- R4.3 is affected and both commits cherry-pick cleanly. Conflicts with #810 and draft #901; I can rebase if needed.

</details>

Related to QubesOS/qubes-issues#11121

Written with AI assistance.
