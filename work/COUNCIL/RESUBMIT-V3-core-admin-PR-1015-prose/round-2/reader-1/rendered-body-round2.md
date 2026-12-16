Untrusted content or code in a disposable, such as a file or link the user opens there, controls what runs in that disposable and can reach destinations blocked by the firewall rules the user set for its disposable template. This requires preloading on that template and a firewall change while a preloaded disposable was waiting. The Qubes OS 4.3 initial setup [turns preloading on by default](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/utils.py#L185-L194) on machines with at least 15 GB of memory. On Qubes OS 4.3.2 I showed this by putting a `drop` rule first in the disposable template's firewall. The next `qvm-run --dispvm` used the waiting disposable, which still had only `accept` in the firewall qube. All 3 pings beyond the net qube were answered. With this change, qubesd discarded that disposable and the request ran in a new one, where none was answered.

A preloaded disposable copies its template's firewall rules at creation. `is_preload_outdated()` compares volumes, one feature and properties with the disposable template, but not the firewall, so `request_preload()` hands the disposable out.

`is_preload_outdated()` now also checks for firewall differences. `request_preload()` already discards outdated disposables and takes another or starts a normal one if none is current.

Unlike a property change, a firewall change doesn't replace waiting preloaded disposables at once. The next request discards them because an immediate refresh would also discard disposables still starting or already requested. On the stock package, a request waiting for one stalled.

Template tag changes remain unhandled, the other half of QubesOS/qubes-issues#11372. A disposable can have extra tags (`tag-created-vm-with`), so comparing tags requires deciding which ones count.

The fix comes first, then a separate commit adds a unit check in `test_024_is_preload_outdated` and an integration test.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Related to QubesOS/qubes-issues#11372
