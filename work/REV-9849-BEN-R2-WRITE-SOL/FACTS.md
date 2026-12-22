# Follow-up evidence for council

The [maintainer's comment](https://github.com/QubesOS/qubes-issues/issues/9849#issuecomment-7957866812) asks for links to the exact earlier PRs, a retest with the two recent PRs, and the outcome if a non-dom0 interface qube lacks permission to use bulk fetching. He uses 100 ms as a rule of thumb for showing an intermediate dialog. Leave the quoted earlier comment unchanged.

The earlier six were qubes-core-admin 1046, 1047, 1049, 1050, and 1051, plus qubes-core-admin-client 541. The new pair was qubes-core-admin 1052 and qubes-core-admin-client 561. `RESULTS.md` sections 1 and 2 pin the eight heads. No fix code or new package was made for this reply.

New benchmark: nested Qubes OS R4.4, 306 qubes (15 running), host and dom0 KSM off. `--fix-events-loop` started event dispatch in the running loop for every run; the harness supplied successful-update UI state and measured the real Next handler in dom0. No update, restart, or interface-qube time was measured. "Verbatim" means no prefetch call in the updater; "wired" means the harness invoked it at the start of restart-list population. The client PR calls it from `qvm-ls`, not the updater. The denied timings use injected errors in dom0, with real policy parser evaluation as a separate untimed check.

All values below in ms, recomputed from `next_calls[0].dur_ms` in the trial JSON:

| Arm | Warm median or individual runs | Warm min to max | N warm | First after `qubesd` restart | Next call attempts |
|---|---:|---:|---:|---:|---:|
| A stock | 1126.60 | 1090.12 to 1151.98 | 3 | 1993.73 | 637 |
| D earlier six | 482.92 | 478.94 to 510.83 | 3 | 816.04 | 334 |
| E new pair, verbatim | 1247.61 | 1150.62 to 1275.50 | 3 | 2057.96 | 637 |
| E new pair, wired | 1197.12 | 1127.87 to 1317.56 | 5 | 1324.24 | 332 |
| F all eight, verbatim | 481.57 and 479.39 (median 480.48) | 479.39 to 481.57 | 2 | 1020.75 | 334 |
| F all eight, wired | 395.58 | 361.22 to 410.45 | 5 | 756.64 | 29 |
| G-E new pair, PermissionDenied | 1540.77 | 1308.93 to 1700.01 | 3 | 2495.15 | 638 |
| G-F all eight, PermissionDenied | 524.92 | 519.01 to 534.30 | 3 | 951.06 | 335 |
| G-F all eight, QubesDaemonAccessError | 505.84 | 499.12 to 508.35 | 3 | Not run | 335 |

Arm F-verbatim's first log is named `warm_t1`, but the run script ran it immediately after restarting `qubesd`. `RESULTS.md` labels 481.6 ms as the mixed three-trial median in one table; it is one of the two genuinely warm values. All 52 available profiles entered Summary with 12 restart rows and no actual restart. The five qvm-ls configurations (A, E allowed/denied, F allowed/denied) produced byte-identical output across all three trials in each configuration. The published copies substitute role names, so the SHA-256 in the JSON files is for the original output, not the scrubbed stdout.
