Untrusted content or code in a disposable, such as a file or link the user opens there, controls what runs in that disposable and can reach destinations blocked by the firewall rules the user set for its disposable template. This needs preloaded disposables to be on for that disposable template, and its firewall to have changed while one was waiting. The Qubes OS 4.3 initial setup [turns preloading on by default](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/utils.py#L185-L194) on machines with at least 15 GB of memory. On Qubes OS 4.3.2 I showed this by putting a `drop` rule first in the disposable template's firewall. The next `qvm-run --dispvm` ran in the preloaded disposable that had been waiting. That disposable still had only `accept` in the firewall qube, and 3 of 3 pings beyond the net qube were answered. With this change, qubesd discarded that disposable and the request ran in a new one, where none was answered.

A preloaded disposable copies the firewall rules of its disposable template when it is created. `is_preload_outdated()` compares volumes, one feature and properties with the disposable template, but not the firewall, so `request_preload()` hands the disposable out.

Now `is_preload_outdated()` also reports a firewall that differs from the disposable template's. `request_preload()` already discards an outdated preloaded disposable and takes another one. If none is current, it starts a normal one.

Unlike a property change, a firewall change doesn't replace waiting preloaded disposables at once. The next request discards them instead, because the existing refresh would also discard disposables that are still starting or already requested, and on the stock package a request waiting for such a disposable stalled.

Tags of the disposable template are still not followed. A disposable can carry tags its disposable template doesn't have (`tag-created-vm-with`), so comparing tags needs a decision on which ones count. That is the other half of QubesOS/qubes-issues#11372.

The first commit is the fix. The second adds a unit check in `test_024_is_preload_outdated` and an integration test.

<details><summary><strong>Testing and verification</strong></summary>

I tested on a nested Qubes OS 4.3.2 test system, not on real hardware, with `preload-dispvm-max=1` on the disposable template. I ran the signed `qubes-core-dom0` 4.3.53-1, then 4.3.53 with this change, then the signed package again. With a `drop` rule put first, the stock package ran the next request in the waiting preloaded disposable and 3 of 3 pings were answered, while with the change it ran in a new disposable and 0 of 3 were answered. An unchanged template still hands out its preloaded disposable and refills, a property change still replaces it, and the new integration test (in dom0) and unit test fail on the stock code and pass with the change. I didn't test on real hardware or run the integration test with templates other than fedora-44-xfce; full logs: PROOF_URL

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
