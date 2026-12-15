# TR2d triage (12 Dec 2026, ~12:05-12:25 UTC)

| Item | Verdict | Reason |
|---|---|---|
| Gizooyx/qubes-os-helper#1 | no run needed | Body claims only harness results and says so ("pytest and a fake `qvm-run` ... not tested on a live `dom0`"). The fix PR #2 now carries a live bare-metal 4.3.2 run (tracker 41efbb3). Optional wording update for the two stale phrases: `planned/Gizooyx__qubes-os-helper__1.md`. |
| ben-grande/qusal#147 | run done (agrees with body) | Body states behaviour (items 1-3) with no tier and no trace. Ran items 1 and 3 live on perf2bm (bare-metal 4.3.2, KSM off), main `ec65bd82` vs #148 `5d329b7`: main turns `Endpoint = 0.0.0.0/0:1-65535` into accept any host udp/tcp 1-65535, fails on an IPv6 endpoint (`line 55: ip: unbound variable`); without `DNS=` main drops all new client connections (0/0/0 packets), #148 drops only DNS (3/3/0). Published tracker 34b6a0f. Item 2 not run (code reading; the edit says so). Item 4 untouched (lane T2). Lane I independently published a #148 run at 12:17 (tracker 51103dc, `proofs/ben-grande__qusal__148/`) with the same results. |
| arkenoi/qubes-win-idd-driver#10 | no run needed (linked PR carries the proof) | Body's results are harness/Xvfb and say "not run in dom0". The fix PR #11 carries L7's live bare-metal run with real full-screen dom0 `:0` captures (tracker 9241de6; checked by eye). The edit brings that live result and the full-screen capture into the issue. One phrase ("copying vault's private volume") was not shown live; the policy allows it (`admin.vm.volume.CloneFrom` on `@tag:win-idd-testbed`), so the edit marks it as not run. Nothing contradicted. |

Cleanup: perf2bm qubes `e2e-tr2d-wg`, `e2e-tr2d-cli` removed; `/root/e2e/TR2d` removed; no policy files, no dom0 package
changes, no locks taken (no dom0-global change, no screen use). AWS: qusal clone removed; lane dir keeps `proof/` and these notes.
