# Fact list for the release4.3 PR (D1.1), to be checked against the final diff and the proof

| Fact | Placement | Source |
|---|---|---|
| Symptom: on release4.3 since qubes-core-dom0 4.3.54, a preloaded disposable that is still starting when the preload limit drops is removed from qubesd's list while it keeps starting; its volumes stay in use and the running domain is no longer tracked | V | openQA 209536 test log, objgraph |
| Effect in openQA: system_tests_dispvm fails from TC_21 test_016_preload_race_less on, every later test fails its teardown | V (one clause) | openQA 209536 |
| Cause: #1005 backported "Give insightful name to domain removal method" and "Skip cleanup of named disposables" from #867 without the commits that make kill() and shutdown() cancel a start in progress | V | git log 42db3060^1..42db3060^2 |
| Change: cherry-pick of 9bb1f6d8, 0be71ade, eac5a540, 4baafb2b, with context resolved for release4.3 (no notify_failed_startup(), no lifecycle waiters) | V (short) | branch |
| Our commit on top: no cancel from the domain-stopped handler, because with it an external stop during a disposable start deadlocks on release4.3 | V | e2e S2 (to confirm), code |
| main probably has the same hang through remove_from_disk(); not tested on main | X or reply (separate item, C3.8 c) | code read |
| Ben asked to keep his commits as is with our changes on top (#1005) | V? (one clause, why the shape) | #1005 comment |
| Testing: perf2bm, bare metal, KSM off; signed 4.3.55 vs branch builds; scenarios S1-S7 | T | proof |
| Revert of #1005 as the alternative | hold question, not body | council round 1 |
| 4.3.55 is only in current-testing | X (maybe T) | yum.qubes-os.org |
| Related: QubesOS/qubes-issues#11348 (what #1005 fixed) | trailer `Related to` | #1005 |
