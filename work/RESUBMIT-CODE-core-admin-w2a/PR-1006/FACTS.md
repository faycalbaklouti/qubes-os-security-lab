# Facts: QubesOS/qubes-core-admin#1006 (no text to write now)

Written on 15 Dec 2026 by Claude Opus 5.5 from PR-1006/DECISION.md and the logs it names. Nothing is queued for
#1006, so the prose step has no description or reply to write. This list is for the record and for whoever
decides whether the maintainers should hear about it.

| # | Fact | Evidence |
|---|---|---|
| 1 | Symptom the PR addresses: on hosts with spare memory, idle qubes spend CPU time in `xen-balloon`, because qmemman rewrites every qube's target after almost every memory report. | QubesOS/qubes-issues#11121 (marmarek's log: 354 balances during 661 reports in 82 s) |
| 2 | The smaller rewrite (one condition in `is_balance_req_significant()`: surplus-only balances at most once per 5 s) removes most of those writes. | session 2: 1936 to 210 `memory/target` writes in 180 s; `xen-balloon` CPU time of an idle qube 16.4 s to 4.9 s |
| 3 | It also delays memory for a qube that suddenly allocates more than it has while other qubes hold the spare memory. | session 8: stock 4 of 4 allocations done (89,763 to 181,763 pages swapped out); rewrite 1 of 4 allocating processes killed, the others swapped 240,483 to 348,380 pages |
| 4 | Cause: the raises of the growing qube's target count as surplus moves until it uses more than 77% of its memory, so they wait for the interval. | the XenStore timelines of session 8: first raise after 0.11 to 0.72 s on stock, 0.56 to 1.70 s with the rewrite |
| 5 | Not tested: the PR's head and its rebased version (a timer-based postponement), and a build of main. | DECISION.md, "Not tested" |
| 6 | Nothing is owed on the PR: ben-grande's review of 10 Dec was answered the same day and nobody wrote since. | PR-1006/gh-recheck-1215T1045/, re-read at 13:37 UTC |

Limits for anyone who writes about it: say "in this check" and give the setup; one of four runs ending with a
killed process is not a rate; the rewrite was never pushed, so the PR's head is untested, not shown to be bad.
