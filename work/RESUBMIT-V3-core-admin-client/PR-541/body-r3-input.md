qvm-start-daemon and the domains widget read the power state of the qubes they handle when they start and after every qubesd restart. Each read costs one `admin.vm.CurrentState` call. Both tools already have those states from `admin.vm.List`. On `connection-established`, the handler clears every VM object's cached power state. `refresh_cache()` uses the listed states only for new objects. 

Use the same reply for existing objects with no cached power state. Events can put the cache ahead of the list: `domain-pre-shutdown` sets "Halting" while qubesd still lists the qube as running. With caching off, `get_power_state()` ignores the cached state.

<details><summary><strong>Testing and verification</strong></summary>

I ran the domains widget and `qvm-start-daemon --all --watch` on a Qubes OS 4.3.2 machine with 19 qubes (5 running) and the 4.4 development packages, on `main`, this branch and `main` again, while qubesd logged every dom0 call. Both `main` runs made 39 `admin.vm.CurrentState` calls and this branch made none in each window: 30 s after `systemctl restart qubesd` and 15 s after the tools started. In every run qvm-start-daemon started qubes-guid for a running qube on connection, after the qubesd restart and on a later `domain-start`, and `qvm-ls` showed the right states. The new reconnect test fails on `main` with an unexpected `admin.vm.CurrentState` call and passes on the branch; CI's pylint and unit test results match `main` on every commit. I did not test Qube Manager or release 4.3, whose `VMCollection` and power events differ, so this is for `main` only; PROOF_URL has the full run log, unit test runs, CI logs and scripts.

</details>

<details><summary>Decisive lines</summary>

The 30 s after each qubesd restart, then the daemon checks on this branch:

```
[03:33:19] [main-before] restart window: admin.vm.CurrentState calls: 39; all calls: 130; admin.vm.Create.* and admin.vm.Start calls (other activity): 0
[03:34:37] [branch] restart window: admin.vm.CurrentState calls: 0; all calls: 91; admin.vm.Create.* and admin.vm.Start calls (other activity): 0
[03:35:55] [main-after] restart window: admin.vm.CurrentState calls: 39; all calls: 130; admin.vm.Create.* and admin.vm.Start calls (other activity): 0
[03:34:06] [branch] qvm-start-daemon started qubes-guid for the running test-qube when it connected: yes (144921 /usr/bin/qubes-guid -N test-qube -c 0xcc0000 -i /usr/)
[03:34:39] [branch] after the reconnect qvm-start-daemon started qubes-guid for test-qube again: yes
```

The new reconnect test with the fix reverted:

```
FAIL: test_020_refresh_fills_power_state_cache (qubesadmin.tests.app.TC_00_VMCollection.test_020_refresh_fills_power_state_cache)
AssertionError: Unexpected call ('vm1', 'admin.vm.CurrentState', None, None)
```

</details>

Written with AI assistance: AI agents found the problem, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in the CI image without a check by hand (models: code by Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra).
