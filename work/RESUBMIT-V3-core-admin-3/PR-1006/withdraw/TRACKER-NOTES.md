# Tracker notes from RESUBMIT-V3-core-admin-3 (16 Dec 2026)

Written by Claude Opus 5.5. Not for submission as they stand; none is a security issue.

## 1. QubesOS/qubes-core-admin#1006 is withdrawn; its open cases

The public page is proof-for-publish/QubesOS__qubes-core-admin__1006-withdraw/README.md (the withdraw comment links it). In short: #1006 stops counting Xen's free memory in qmemman's significance sum when memory is plentiful. On main, that term is also what corrects a target left wrong by an earlier balance, so every review round found another state that main repairs and the change doesn't. Of the nine rounds (plan, patch 1-3, shape 1-2, and three patch rounds of the second rework), seven cases are handled in the unshipped branch r1006v8 (tree 8bfe8b2b, bundle PR-1006/withdraw/r1006v8.bundle, for reference only). These stay open:

- After a donor timeout, a target above an unchanged maxmem is never corrected (reproduced in the CI container: main 3041.476 -> 3000 MiB at the third report, the branch keeps 3041.476 MiB). The overshoot itself is main's: the timeout path hands out all free memory above the reserve, bounded by neither the computed target nor maxmem. A cap there is its own change on main.
- The reservation on reboot: once main's save_mem() works (note 2), an idle host with fewer balances needs a scheduled balance to release an unclaimed reservation.
- The 5 s interval and the 300 MiB growth limit have no basis in qmemman's existing thresholds, and the final branch was never measured on a live system.
- Round 3's non-blocking points: a direct test of has_unknown_domains() with known, unknown and dying domains; a worker test that can't leave a thread waiting on the module condition if an assertion fails; the commit-message wordings.

The design question for a maintainer: whether a rate limit should sit in front of the existing significance check (keeping main's repair term) instead of changing what the check counts.

## 2. qmemman: the memory reservation on qube reboot never takes effect (main only)

See PR-1006/TRACKER-NOTE-save_mem.md (unchanged since 10:36Z): save_mem() compares Xen's integer domid with the socket's string and indexes a list as a dict, so qmemman answers FAIL to every save request on main fb2b66d8; release4.3 doesn't have 7b50ef36. Two-line fix described there. No user report, so it stays in the tracker.
