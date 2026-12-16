Untrusted content or code in a preloaded disposable, for example a file or link the user opens there, can reach destinations that its disposable template's firewall blocks. This happens when the rules changed while the disposable was waiting, because the net qube still enforces the old rules for it. It needs preloaded disposables on for that disposable template. The Qubes OS 4.3 initial setup turns them on by default on machines with at least 15 GB of memory ([utils.py](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/utils.py#L185-L194)). On Qubes OS 4.3.2 I showed this by putting a `drop` rule first in the disposable template's firewall. The next `qvm-run --dispvm` ran in the preloaded disposable that had been waiting, which still had only `accept` in the firewall qube, and 3 of 3 pings beyond the net qube were answered. With this change qubesd discarded that disposable and ran the request in a new one, and no ping was answered.

A preloaded disposable copies its disposable template's firewall rules when it is created. `is_preload_outdated()` compares volumes, one feature and properties with the disposable template, but not the firewall, so `request_preload()` hands the disposable out with the old rules.

Now `is_preload_outdated()` also reports a firewall that differs from the disposable template's. `request_preload()` already discards an outdated preloaded disposable and takes another one or, if none is current, starts a normal one. Unlike a property change, a firewall change doesn't replace waiting preloaded disposables at once: the next request discards them, and the refresh path also discards ones still starting or already requested.

Tags of the disposable template are still not followed. A disposable can carry tags its disposable template doesn't have (`tag-created-vm-with`), so comparing tags first needs a decision on which ones count. That is the other half of #11372.

The first commit is the fix. The second adds its tests: a unit check in `test_024_is_preload_outdated` and an integration test next to its siblings.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on a nested Qubes OS 4.3.2 test system, not real hardware, with `preload-dispvm-max=1` on the disposable template, in three runs: the signed `qubes-core-dom0` 4.3.53-1, then 4.3.53 with this change, then the signed package again. After a `drop` rule was put first, the stock package ran the next request in the waiting preloaded disposable and 3 of 3 pings were answered; with the change it ran in a new disposable and 0 of 3 were answered. An unchanged template still hands out its preloaded disposable and refills, a property change still replaces it, and the new integration test (in dom0) and unit test fail on the stock code and pass with the change. I didn't test on real hardware or run the integration test with templates other than fedora-44-xfce. Full logs: PROOF_URL

</details>

<details><summary>Decisive lines</summary>

Stock 4.3.53, the request after the rule change:

```
    disp3490 (10.138.13.188) in the QubesDB of sys-firewall: 0000 = action=accept policy = drop 
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp3490 3 packets transmitted, 3 received, 0% packet loss, time 2007ms 
```

With this change:

```
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp9475 3 packets transmitted, 0 received, +3 errors, 100% packet loss, time 2022ms 
      qubesd: WARNING: vm.disp3103: Discarding preloaded disposable as it has firewall: rules
      qubesd: WARNING: vm.test-dvm: Found only outdated preloaded qube(s), falling back to normal disposable
```

</details>

Related to QubesOS/qubes-issues#11372
