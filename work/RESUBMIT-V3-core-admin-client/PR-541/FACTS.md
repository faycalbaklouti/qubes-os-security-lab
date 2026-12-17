# Facts for QubesOS/qubes-core-admin-client#541 (revision 711a7df..6ae22af on main 5045a7b)

Written by Claude Opus 5.5 from the final diff (final.diff), the commit messages and this lane's logs, 17 Dec 2026, after the rebase onto `main` with #445. The 16 Dec version is FACTS.md.20261216. Placement: V visible text, T bold "Testing and verification" fold, F plain trace fold, P proof page only, X leave out.

## The item

- PR: https://github.com/QubesOS/qubes-core-admin-client/pull/541, branch `power-state-from-vm-list`, base `main`. Kind and priority: `[perf:low]`, unchanged.
- Title: `Fill empty power state caches from admin.vm.List [perf:low]` (the fix commit's subject plus the tag), unchanged.
- Three commits on `main` 5045a7b: a test that passes on `main` (a power state set by an event survives a refresh), the fix, and a test that needs the fix (existing qubes get their state from the list after a reconnect). Messages unchanged.
- No issue exists, so there is no issue line. No companion PR. Nobody asked for a change on the PR, so no reply goes with it.

## What goes wrong (V)

- qvm-start-daemon and the domains widget read the power state of the qubes they handle each time they connect or reconnect to qubesd: when they start, and after every qubesd restart.
- Each read is one `admin.vm.CurrentState` call, although the `admin.vm.List` reply that both tools fetch first already contains each qube's state.

## Cause (V)

- The `connection-established` handler clears the cached power state of every existing VM object. `refresh_cache()` uses the state from the list reply only for objects it creates, so the existing objects ask qubesd one by one. This is still so on `main` after #445 (merged 17 Dec), which rewrote `refresh_cache()`.

## The change (V)

- `refresh_cache()` fills an existing object's empty power state cache from the same reply, in the loop that already reconciles existing objects with it.
- A cached state stays. Events can put it ahead of the list: `domain-pre-shutdown` sets "Halting" while qubesd still lists the qube as running.
- With caching off, `get_power_state()` ignores the cached state (on `main` since #445), so nothing changes then.

## Overlap (X in the body)

- #445 is merged, and this branch sits on top of it: the sentence about the conflict with draft #445 goes. The rebase itself is history, so the body doesn't narrate it (P: `git merge-tree` output shows the posted head conflicts with `main` and the branch merges cleanly).

## Verification (T: three to five sentences; F: decisive lines)

- Where: the same bare-metal Qubes OS 4.3.2 machine as on 16 Dec (Xen 4.19.6, KSM off in dom0), now with 19 qubes, 5 running. It had qubes-core-dom0 built from qubes-core-admin `main` d6f47cb4 and client RPMs built from `main` 5045a7b and from this branch 6ae22af (the 4.4 development packages, because the cache depends on the power events `main` has). Three arms: `main`, this branch, `main` again. In each arm the domains widget and `qvm-start-daemon --all --watch` ran on that library while qubesd logged every dom0 call (`QUBES_LOG_DOM0_CALL=1`). No other qube was created or started in any measured window.
- Before and after (dom0 totals from qubesd's log, not per process):

| | main | this branch | main again |
|---|---|---|---|
| `admin.vm.CurrentState` calls, 30 s after `systemctl restart qubesd` | 39 | 0 | 39 |
| all dom0 calls in those 30 s | 130 | 91 | 130 |
| `admin.vm.CurrentState` calls, 15 s after both tools start | 39 | 0 | 39 |
| all dom0 calls in those 15 s | 327 | 288 | 327 |

- Normal use, every arm: qvm-start-daemon started qubes-guid for a qube that was already running when it connected. Its qubes-guid was then stopped and qubesd restarted, and the daemon started it again after reconnecting. It also started it on a later `domain-start`. `qvm-ls` showed the right states, and both tools kept running.
- Unit tests in the CI image (`qubesos-ci` plus the jobs' packages, as `gitlab-runner`): the reconnect test fails on `main` 5045a7b and with the fix reverted (an unexpected `admin.vm.CurrentState` call). The event test fails when the fill also overwrites a cached state. Both pass on the branch. CI's two jobs ran on `main` and on each commit: pylint 10.00/10 everywhere, and the full test job had the same 2 errors on `main` and on each commit, both from `test_300_r4_no_space`, which needs `sudo mount` of a tmpfs that the container can't do; so the change adds no failure.
- Not tested: Qube Manager, and release 4.3. 4.3 makes the same calls, but its `VMCollection` and power events differ, so this change is for `main` only.
- Proof page with the full run log, the unit arms, the CI logs and the scripts: PROOF_URL

## Decisive lines (F)

From logs/run.log on the proof page, one line per arm for the 30 s after the qubesd restart, then the daemon checks with this branch:

```
[03:33:19] [main-before] restart window: admin.vm.CurrentState calls: 39; all calls: 130; admin.vm.Create.* and admin.vm.Start calls (other activity): 0
[03:34:37] [branch] restart window: admin.vm.CurrentState calls: 0; all calls: 91; admin.vm.Create.* and admin.vm.Start calls (other activity): 0
[03:35:55] [main-after] restart window: admin.vm.CurrentState calls: 39; all calls: 130; admin.vm.Create.* and admin.vm.Start calls (other activity): 0
[03:34:06] [branch] qvm-start-daemon started qubes-guid for the running test-qube when it connected: yes (144921 /usr/bin/qubes-guid -N test-qube -c 0xcc0000 -i /usr/)
[03:34:39] [branch] after the reconnect qvm-start-daemon started qubes-guid for test-qube again: yes
```

From logs/unit-arms-gitlab-runner.log, the new reconnect test with the fix reverted:

```
FAIL: test_020_refresh_fills_power_state_cache (qubesadmin.tests.app.TC_00_VMCollection.test_020_refresh_fills_power_state_cache)
AssertionError: Unexpected call ('vm1', 'admin.vm.CurrentState', None, None)
```

## Proof page only (P)

- A first run at 03:27 UTC counted no call in any window, `main` included: other tests on the machine move the dom0 clock, so the journal's wall-clock timestamps are out of order and `journalctl --since/--until` missed the entries. The run that counts (03:32 to 03:36 UTC) reads the journal by cursor instead, with the same 15 s and 30 s windows. The first run's daemon checks passed in every arm; its log is logs/run1-timefilter.log.
- `git merge-tree`: the posted head 3e3dbeb conflicts with `main` 5045a7b in `qubesadmin/app.py` and `qubesadmin/tests/app.py`; the branch merges cleanly (logs/merge-tree-main.txt).
- One `ProtocolError: no such method: 'admin.vm.device.webcam.Attached'` in the user journal per arm, `main` included.

## Leave out (X)

- This PR's history (the text describes the branch as it is now).
- Lab qube names, lane names, host names and boot IDs.
- The screen captures of the widget menu: they show other tests' windows on the shared machine, so they stay out of the public proof.
