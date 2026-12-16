Untrusted content or code in a disposable, such as a file or link the user opens there, controls what runs in that disposable and can reach destinations blocked by the firewall rules the user set for its disposable template. This requires preloading on that template and a firewall change while a preloaded disposable was waiting. The Qubes OS 4.3 initial setup [turns preloading on by default](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/utils.py#L185-L194) on machines with at least 15 GB of memory. On Qubes OS 4.3.2 I showed this by putting a `drop` rule first in the disposable template's firewall. The next `qvm-run --dispvm` used the waiting disposable, which still had only `accept` in the firewall qube. All 3 pings beyond the net qube were answered. With this change, qubesd discarded that disposable and the request ran in a new one, where none was answered.

A preloaded disposable copies its template's firewall rules at creation. `is_preload_outdated()` compares volumes, one feature and properties with the disposable template, but not the firewall, so `request_preload()` hands the disposable out.

`is_preload_outdated()` now also checks for firewall differences. `request_preload()` already discards outdated disposables and takes another or starts a normal one if none is current.

Unlike a property change, a firewall change doesn't replace waiting preloaded disposables at once. The next request discards them because an immediate refresh would also discard disposables still starting or already requested. On the stock package, a request waiting for one stalled.

Template tag changes remain unhandled, the other half of QubesOS/qubes-issues#11372. A disposable can have extra tags (`tag-created-vm-with`), so comparing tags requires deciding which ones count.

<details><summary><strong>Testing and verification</strong></summary>

I tested on nested Qubes OS 4.3.2 with `preload-dispvm-max=1` on the disposable template. I ran the signed `qubes-core-dom0` 4.3.53-1, then 4.3.53 with this change, then the signed package again. With `drop` first, the next request used the waiting disposable on stock (3 of 3 pings answered) and a new one with the fix (0 of 3). An unchanged template still hands out its preloaded disposable and refills, a property change still replaces it, and the new integration test (in dom0) and unit test fail on the stock code and pass with the change. I didn't test on real hardware or run the integration test with templates other than fedora-44-xfce; full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-core-admin__1015-r2/README.md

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

Written with AI assistance: AI models found the bug, wrote the patch and this text and ran the tests on a nested Qubes OS 4.3.2 system, with no check by hand.
