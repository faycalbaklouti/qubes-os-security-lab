Detaching a block device fails on your branch, and attaching it again is refused. The `device-list-attached:block` cache is filled before the attach and never updated, so the detach says the device is not attached. The attachment map keeps the old frontend, so the reattach says it already is. Six existing block unit tests fail on your head through the blockStats probe. Listing dom0's attached PCI devices raises AttributeError, because the pvh check reads `virt_mode` and dom0 has none. These caches can't be invalidated reliably on Xen: libvirt's libxl driver emits none of the device-added or device-removed events your TODO suggests.

Six commits go on top of yours, as you asked. The first drops the block attachment caches and the blockStats probe. The second drops the PCI lifetime caches, their attach and detach handlers and the pvh check. The handlers and `find_unused_frontend` are back as on your base. Your node device XML memo per `PCIDevice` stays, holding only the XML string, so a listed PCI device reads its node XML once instead of twice. The fourth commit is the replacement: the `device-list:block` handler builds the attachment map once per listing, with the `get_device_attachments()` pass the extension already has, and gives it to every device it lists. Each listing is one snapshot and nothing is kept between listings, so nothing needs invalidating. Nothing caches the domain XML. The other three commits are tests.

The cost on main is the number of XMLDesc calls, not the call itself. One takes about 0.15 ms, and a six-device listing with 13 running qubes made 63 of them, because each device read running qube after running qube until it found its frontend. With one pass per listing, that listing makes 13 XML reads and qubesd load makes 26 instead of 312.

The one limitation: a device looked up on its own, outside a listing, still reads the XML of every running qube on each access.

<details><summary><strong>Testing and verification</strong></summary>

With the same commits on main, the six-device listing went from 20-35 ms to 5-6 ms in-process, and `qvm-block ls` from the 4.3.53 package went from 402/406 ms to 237 ms median. I didn't measure again on this branch. The code these commits add is the same here, only the base is older. Method, raw numbers and scripts are on the [benchmark page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6c76567eb4986aff96f151ad984fcc3742c46d50/proofs/QubesOS__qubes-core-admin__855-benchmarks/README.md).

I ran the integration test `qubes.tests.integ.devices_block` TC_10_Attach test_000_attach_reattach, with the new assertions, on a bare-metal Qubes OS 4.3.53 dom0 with qubesd stopped and the branch's code on PYTHONPATH (the installed package's libvirt templates and extension entry points are the same as on your base): your base passes, your head fails the detach and the reattach, this PR passes. In the CI container, `python3 -m qubes.tests.run` goes from 25 failures on your head to 19 here; the six block tests above fail on your head and pass here, and nothing fails only here. The two new unit tests fail on your base, on your head and with the two fix commits reverted. black is clean on the touched files, pylint is 10.00/10 on the two modules, mypy has the same three errors as your head. I had no PCI device attached to a qube on this host, so the PCI listing of a running qube's attached devices is not covered. Results, logs, the six patches and the scripts: PROOF_URL

</details>

<details><summary>Integration test, your head</summary>

```
qubes.exc.DeviceNotAssigned: 'block device loop0 not attached to test-inst-front'
qubes.exc.DeviceAlreadyAttached: 'Device test-inst-back:loop0::0 already attached to test-inst-front'
FAILED (failures=2, errors=2)
```

</details>

<details><summary>Integration test, this PR</summary>

```
qubes.tests.integ.devices_block/TC_10_Attach_fedora-44-xfce/test_000_attach_reattach ... ok
Ran 1 test in 20.134s
OK
```

</details>

<details><summary>Unit tests, your head and this PR</summary>

```
Ran 1044 tests in 78.983s
FAILED (failures=25, errors=77, skipped=127, expected failures=3)
```

```
Ran 1046 tests in 89.987s
FAILED (failures=19, errors=77, skipped=127, expected failures=3)
```

</details>

<details><summary>Timing, main and the same commits on main</summary>

```
block available: dom0=13.73ms/38xml/46lv, backend=35.32ms/63xml/78lv
block available: dom0=4.64ms/13xml/16lv, backend=5.9ms/13xml/16lv
```

</details>

Related to QubesOS/qubes-core-admin#855.

Written with AI assistance: Claude Fable 5.1 wrote the six commits, ran the measurements and wrote this text; Claude Opus 5.5 put the commits on this branch, adapted the tests and two commit messages, and ran the tests here; GPT 6.3 Astra reviewed the plan, the patch, both trees and this text; nothing was checked by hand.
