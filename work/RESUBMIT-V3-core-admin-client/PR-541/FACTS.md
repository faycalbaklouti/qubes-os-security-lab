# Facts for QubesOS/qubes-core-admin-client#541 (revision 84517bc..39e87cb)

Written by Claude Opus 5.5 from the final diff (final.diff), the commit messages and this lane's logs, 16 Dec 2026. Placement: V visible text, T bold "Testing and verification" fold, F plain trace fold, P proof page only, X leave out.

## The item

- PR: https://github.com/QubesOS/qubes-core-admin-client/pull/541, branch `power-state-from-vm-list`, base `main`. Kind and priority: `[perf:low]`, unchanged.
- Title: `Fill empty power state caches from admin.vm.List [perf:low]`, which is the fix commit's subject plus the tag.
- Three commits: a test that passes on `main` (a power state set by an event survives a refresh), the fix, and a test that needs the fix (existing qubes get their state from the list after a reconnect).
- No issue exists, so there is no issue line. No companion PR. Nobody asked for a change on the PR, so no reply goes with it.

## What goes wrong (V)

- qvm-start-daemon and the domains widget read the power state of the qubes they handle each time they connect or reconnect to qubesd: when they start, and after every qubesd restart.
- Each read is one `admin.vm.CurrentState` call, although the `admin.vm.List` reply that both tools fetch first already contains each qube's state.
- On the test machine (24 qubes, 8 running) that was 49 `admin.vm.CurrentState` calls in the 30 s after a qubesd restart, with the tools running on `main`.

## Cause (V)

- The `connection-established` handler clears the cached power state of every existing VM object. `refresh_cache()` uses the state from the list reply only for objects it creates, so the existing objects ask qubesd one by one.

## The change (V)

- `refresh_cache()` fills an existing object's empty power-state cache from the same reply, in the loop that already reconciles existing objects with it.
- A cached state stays. Events can put it ahead of the list: `domain-pre-shutdown` sets "Halting" while qubesd still lists the qube as running.
- Nothing changes when caching is off: `refresh_cache()` already drops the state from the reply then.

## Overlap (V, one sentence)

- Draft #445 also rewrites `refresh_cache()`, so the two conflict there. Merging #445's head into this branch conflicts in `qubesadmin/app.py` and `qubesadmin/tests/app.py` (P: `git merge-tree` output).

## Verification (T: three to five sentences; F: decisive lines)

- Where: a bare-metal Qubes OS 4.3.2 machine (Xen 4.19.6, 24 qubes, 8 running). It had qubes-core-dom0 built from qubes-core-admin `main` d6f47cb4 and client RPMs built from `main` e0746d6 and from this branch, the 4.4 development packages, because the cache depends on the power events `main` has. Three arms: `main`, this branch, `main` again. In each arm the domains widget and `qvm-start-daemon --all --watch` ran on that library while qubesd logged every dom0 call (`QUBES_LOG_DOM0_CALL=1`). No other qube was created or started in any measured window.
- Before and after (dom0 totals from qubesd's log, not per process):

| | main | this branch | main again |
|---|---|---|---|
| `admin.vm.CurrentState` calls, 30 s after `systemctl restart qubesd` | 49 | 0 | 49 |
| all dom0 calls in those 30 s | 169 | 127 | 176 |
| `admin.vm.CurrentState` calls, 15 s after both tools start | 51 | 1 | 50 |

  The one call with the branch was for the test qube, which was started just before the tools.
- Normal use, every arm: qvm-start-daemon started qubes-guid for a qube that was already running when it connected. Its qubes-guid was then stopped and qubesd restarted, and the daemon started it again after reconnecting. It also started it on a later `domain-start`. `qvm-ls` showed the right states, and both tools kept running.
- Unit tests in the CI image (`qubesos-ci` plus the jobs' packages, Python 3.15.2, as `gitlab-runner` and as root): the reconnect test fails on `main` and with the fix reverted (an unexpected `admin.vm.CurrentState` call). The event test fails when the fill also overwrites a cached state. Both pass on the branch. CI's two jobs ran on `main` and on each commit. pylint passed everywhere (10.00/10, no messages). The full test job had the same 2 errors on `main` and on each commit, both from `test_300_r4_no_space`, which needs `sudo mount` of a tmpfs that the container can't do; so the change adds no failure.
- Not tested: Qube Manager, and release 4.3. 4.3 makes the same calls, but its `VMCollection` and power events differ, so this change is for `main` only.
- Proof page with the full run log, the unit arms, the CI logs and the scripts: PROOF_URL

## Decisive lines (F)

From logs/run.log on the proof page, one line per arm for the 30 s after the qubesd restart, then the daemon checks with this branch:

```
[04:25:29] [main-before] restart window: admin.vm.CurrentState calls: 49; all calls: 169; admin.vm.Create.* and admin.vm.Start calls (other activity): 0
[04:26:56] [branch] restart window: admin.vm.CurrentState calls: 0; all calls: 127; admin.vm.Create.* and admin.vm.Start calls (other activity): 0
[04:28:17] [main-after] restart window: admin.vm.CurrentState calls: 49; all calls: 176; admin.vm.Create.* and admin.vm.Start calls (other activity): 0
[04:26:17] [branch] qvm-start-daemon started qubes-guid for the running test-qube when it connected: yes (3392144 /usr/bin/qubes-guid -N test-qube -c 0xcc0000 -i /usr)
[04:26:56] [branch] after the reconnect qvm-start-daemon started qubes-guid for test-qube again: yes
```

From logs/unit-arms-gitlab-runner.log, the new reconnect test with the fix reverted:

```
FAIL: test_014_refresh_fills_power_state_cache (qubesadmin.tests.app.TC_00_VMCollection.test_014_refresh_fills_power_state_cache)
AssertionError: Unexpected call ('vm1', 'admin.vm.CurrentState', None, None)
```

## Leave out (X)

- The posted version's design and this PR's history (the text describes the branch as it is now).
- Lab qube names, lane names, host names and boot IDs.
- The screen captures of the widget menu: they show other tests' windows on the shared machine, so they stay out of the public proof. The menu listed the test qube as running after the reconnect and not after its shutdown, in all three arms.
- The one full-suite run that also hit an Xvfb error in `test_071_validators` while other containers ran at the same time; run alone, that commit shows only the 2 errors `main` has.
