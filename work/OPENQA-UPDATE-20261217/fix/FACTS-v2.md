# Facts for the release4.3 PR text (version 2, after ben's request of 17 Dec 20:45 UTC)

Readers: marmarek (merges release4.3) and ben-grande (author of #867). Target branch release4.3 (4.3.55, d092db8b).

| Fact | Where it goes | Source |
|---|---|---|
| A preloaded disposable can be deleted while it is still starting: the preload code calls `DispVM.cleanup()` on a preload that has no domain yet, `kill()` raises "Domain is powered off", `cleanup()` deletes it, the start goes on with a qube qubesd no longer tracks, its volumes are in use | visible | openQA job 209536 test log; code |
| openQA's `system_tests_dispvm` breaks from `test_016_preload_race_less` on | visible (one clause) | job 209536: 30 tests from test_016 on fail their teardown |
| ben asked for a fix instead of a revert | visible, linked | status room message, 17 Dec 20:45:53 UTC (event $qiYSW947nmGtbULpR639GB6ozuGr80HTRy121KF_iAA) |
| Regression from #1005, first in qubes-core-dom0 4.3.55 (the #1005 merge is after "version 4.3.54") | visible | `git merge-base --is-ancestor` on the tags |
| #1005 took "Skip cleanup of named disposables" from #867 but not the commits that make `kill()` cancel a start in progress | visible | merges of #867 (main) and #1005 (release4.3) |
| Fix: `cleanup()` takes the qube's startup lock, as `admin.vm.Remove` does, so it waits for the start before it checks whether the qube still exists (every caller of `cleanup()`) | visible | branch release4.3-dispvm-cleanup-lock, tree 23f57aaf |
| The whole dispvm job wasn't run on the branch; ask for an openQA run | visible (the one case a reviewer would assume was tested) | no exclusive test machine; #1005 got no openQA summary |
| Testing: bare-metal 4.3.2, signed 4.3.55 (current-testing) vs branch RPM; test_016 doesn't hit the race there; net qube scenario twice each: 4.3.55 leaves the preload running untracked with its volumes, the branch kills and removes it after its start | testing fold | proof live/arm-B0z.log, live/arm-Cz.log |
| TC_21 and TC_20 fedora same on both packages (test_021 fails on both: no net qube; two TC_20 GUI tests fail on both); TC_10 and TC_04 pass with the branch; one harness line changed for both (default_netvm.name); user-level scenarios as on 4.3.55; unit test fails without the fix, passes with it | testing fold | proof live/s7.*, unit/ |
| Not tested: TC_20 Debian/Whonix and its test_100, main | testing fold | |
| Why not the cancellation backport: on the proof page and in the status room reply, not in the body | proof link | PLAN.md, council OPENQA-UPDATE-20261217-dispvm-v2 |
| Disclosure: written by Claude Opus 5.5, reviewed by GPT 6.3 Astra | last line | lane and council records |

Earlier PR-text council (OPENQA-UPDATE-20261217-dispvm-prtext, rounds 1-3) restored "got no answer within 150 s" three
times; that sentence is no longer in the body (the cancellation story moved to the proof page).
