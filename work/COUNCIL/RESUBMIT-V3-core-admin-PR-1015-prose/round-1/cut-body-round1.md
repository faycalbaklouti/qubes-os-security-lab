Untrusted content or code in a preloaded disposable, for example a file or link the user opens there, can reach destinations that its disposable template's firewall blocks. If preloading is enabled for that template and its rules change while the disposable waits, the net qube still enforces the old rules. Qubes OS 4.3 initial setup enables preloading by default on machines with at least 15 GB of memory ([utils.py](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/utils.py#L185-L194)). On Qubes OS 4.3.2 I showed this by putting a `drop` rule first in the disposable template's firewall. The next `qvm-run --dispvm` used the waiting disposable, which still had only `accept` in the firewall qube. All 3 pings beyond the net qube were answered. With this change qubesd discarded it and ran the request in a new disposable. No ping was answered.

A preloaded disposable copies its template's firewall rules at creation. `is_preload_outdated()` compares volumes, one feature and properties with the disposable template, but not the firewall, so `request_preload()` hands the disposable out with the old rules.

`is_preload_outdated()` now also reports firewall differences. `request_preload()` already discards outdated disposables and takes another or starts a normal one if none is current. Unlike a property change, a firewall change doesn't replace waiting preloaded disposables at once: the next request discards them, and the refresh path also discards ones still starting or already requested.

Template tag changes remain out of scope (#11372): a disposable can have extra tags (`tag-created-vm-with`), so comparing tags requires deciding which ones count.

The first commit fixes the bug; the second adds a unit check in `test_024_is_preload_outdated` and an integration test alongside the others.

<details><summary><strong>Testing and verification</strong></summary>

I tested on nested Qubes OS 4.3.2, with `preload-dispvm-max=1` on the disposable template, in three runs: the signed `qubes-core-dom0` 4.3.53-1, then 4.3.53 with this change, then the signed package again. After a `drop` rule was put first, the stock package ran the next request in the waiting preloaded disposable and 3 of 3 pings were answered; with the change it ran in a new disposable and 0 of 3 were answered. An unchanged template still hands out its preloaded disposable and refills, a property change still replaces it, and the new integration test (in dom0) and unit test fail on the stock code and pass with the change. I didn't test on real hardware and ran the integration test only with fedora-44-xfce. Full logs: PROOF_URL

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
