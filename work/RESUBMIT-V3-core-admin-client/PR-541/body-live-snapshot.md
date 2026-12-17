qvm-start-daemon and the domains widget read the power state of the qubes they handle when they start and after every qubesd restart. Each read costs one `admin.vm.CurrentState` call, though both tools first fetch `admin.vm.List`, which already reports each qube's state. The `connection-established` handler clears every existing VM object's cached power state. `refresh_cache()` uses the listed states only for new objects. 

Use the same reply for existing objects with no cached power state. Events can put the cache ahead of the list: `domain-pre-shutdown` sets "Halting" while qubesd still lists the qube as running. With caching off, `refresh_cache()` already discards the listed state.

Draft #445 conflicts here because it also rewrites `refresh_cache()`.

<details><summary><strong>Testing and verification</strong></summary>

I ran the domains widget and `qvm-start-daemon --all --watch` on a Qubes OS 4.3.2 machine with 24 qubes (8 running) and the 4.4 development packages, on `main`, this branch and `main` again, while qubesd logged every dom0 call. In the 30 s after `systemctl restart qubesd`, `main` made 49 `admin.vm.CurrentState` calls in both arms and this branch made none; in the 15 s after the tools started, `main` made 51 and 50 and the branch made 1, for a qube I had started just before them. In every arm qvm-start-daemon started qubes-guid for a running qube when it connected, again after the qubesd restart, and on a later `domain-start`, and `qvm-ls` showed the right states. The new reconnect test fails on `main` with an unexpected `admin.vm.CurrentState` call and passes on the branch; CI's pylint and unit test jobs give the same result on each commit as on `main`. I did not test Qube Manager or release 4.3, whose `VMCollection` and power events differ, so this is for `main` only; the full run log, the unit test arms, the CI logs and the scripts are at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-core-admin-client__541-r3/README.md.

</details>

<details><summary>Decisive lines</summary>

The 30 s after each qubesd restart, then the daemon checks on this branch:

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

Written with AI assistance: AI agents found the problem, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in the CI image without a check by hand (models: code by Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra).
