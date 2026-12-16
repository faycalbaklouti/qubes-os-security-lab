qvm-start-daemon and the domains widget read the power state of the qubes they handle each time they connect or reconnect to qubesd: when they start, and after every qubesd restart. Each read is one `admin.vm.CurrentState` call, although the `admin.vm.List` reply that both tools fetch first already contains each qube's state. The `connection-established` handler clears the cached power state of every existing VM object, and `refresh_cache()` takes the states from the list reply only for the objects it creates. On a machine with 24 qubes, 8 of them running, that was 49 `admin.vm.CurrentState` calls in the 30 s after a qubesd restart.

Fill the power state of existing objects from the same reply, but only where none is cached. Events can put the cache ahead of the list: `domain-pre-shutdown` sets "Halting" while qubesd still lists the qube as running. Nothing changes when caching is off, because `refresh_cache()` already drops the state from the reply then.

Draft #445 also rewrites `refresh_cache()`, so the two conflict there.

<details><summary><strong>Testing and verification</strong></summary>

I ran the domains widget and `qvm-start-daemon --all --watch` on a Qubes OS 4.3.2 machine with 24 qubes (8 running) and the 4.4 development packages, on `main`, on this branch and on `main` again, while qubesd logged every dom0 call. In the 30 s after `systemctl restart qubesd`, `main` made 49 `admin.vm.CurrentState` calls in both arms and this branch made none; in the 15 s after the tools started, `main` made 51 and 50 and the branch made 1, for a qube I had started just before them. In every arm qvm-start-daemon started qubes-guid for a running qube when it connected, again after the qubesd restart, and on a later `domain-start`, and `qvm-ls` showed the right states. The new reconnect test fails on `main` with an unexpected `admin.vm.CurrentState` call and passes on the branch; CI's pylint and unit test jobs give the same result on each commit as on `main`. I did not test Qube Manager or release 4.3, whose `VMCollection` and power events differ, so this is for `main` only; the full run log, the unit test arms, the CI logs and the scripts are at PROOF_URL.

</details>

<details><summary>Decisive lines</summary>

From the run log, the 30 s after the qubesd restart in each arm, then the daemon checks on this branch:

```
[04:25:29] [main-before] restart window: admin.vm.CurrentState calls: 49; all calls: 169; admin.vm.Create.* and admin.vm.Start calls (other activity): 0
[04:26:56] [branch] restart window: admin.vm.CurrentState calls: 0; all calls: 127; admin.vm.Create.* and admin.vm.Start calls (other activity): 0
[04:28:17] [main-after] restart window: admin.vm.CurrentState calls: 49; all calls: 176; admin.vm.Create.* and admin.vm.Start calls (other activity): 0
[04:26:17] [branch] qvm-start-daemon started qubes-guid for the running test-qube when it connected: yes (3392144 /usr/bin/qubes-guid -N test-qube -c 0xcc0000 -i /usr)
[04:26:56] [branch] after the reconnect qvm-start-daemon started qubes-guid for test-qube again: yes
```

The new reconnect test with the fix reverted:

```
FAIL: test_014_refresh_fills_power_state_cache (qubesadmin.tests.app.TC_00_VMCollection.test_014_refresh_fills_power_state_cache)
AssertionError: Unexpected call ('vm1', 'admin.vm.CurrentState', None, None)
```

</details>
