Block detach and reattach fail on your branch. The `device-list-attached:block` cache misses the new attachment, so detach reports none. The map keeps the old frontend, so reattach reports an existing attachment. Listing dom0's PCI attachments raises AttributeError: the pvh check reads `virt_mode`, which dom0 lacks. Xen lacks reliable cache invalidation: libvirt's libxl driver emits neither device-added nor device-removed events.

Dropping the block attachment caches and blockStats probe restores the original handlers and `find_unused_frontend`. This also drops the PCI lifetime caches, their attach/detach handlers and the pvh check. Each `PCIDevice` stores only its node XML string and reads it once per listing instead of twice. The `device-list:block` handler shares one `get_device_attachments()` map per listing. The map lasts one listing, so it needs no invalidation. Domain XML isn't cached.

On main, each device scans running qubes for its frontend. Listing six devices with 13 running qubes took 63 XMLDesc calls at about 0.15 ms each. One pass cuts the listing to 13 XML reads and qubesd load from 312 to 26.

Individual lookups still read every running qube's XML.

<details><summary><strong>Testing and verification</strong></summary>

With the same commits on main, the six-device listing went from 20-35 ms to 5-6 ms in-process, and `qvm-block ls` from the 4.3.53 package went from 402/406 ms to 237 ms median. I didn't retime this older base; the added code is identical. Method, raw numbers and scripts are on the [benchmark page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6c76567eb4986aff96f151ad984fcc3742c46d50/proofs/QubesOS__qubes-core-admin__855-benchmarks/README.md).

I ran `test_000_attach_reattach` with the new assertions on a bare-metal Qubes OS 4.3.53 dom0, with qubesd stopped and the branch's code on PYTHONPATH. The installed libvirt templates and extension entry points match your base. Your base and this PR pass; your head fails both detach and reattach. In the CI container, `python3 -m qubes.tests.run` drops from 25 failures on your head to 19 here. All six were due to the blockStats probe. No new failures. Both new unit tests fail on your base, your head and with both fixes reverted. black is clean on the touched files, pylint is 10.00/10 on the two modules, mypy has the same three errors as your head. I couldn't test listing a running qube's PCI attachments: no qube here had one. Results, logs, the six patches and the scripts: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1c477ae520d6613c79563c91f000d36be2524f4a/proofs/QubesOS__qubes-core-admin__855-ben-branch/README.md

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

Written with AI assistance: Claude Fable 5.1 wrote the six commits, ran the measurements and wrote this text; Claude Opus 5.5 put the commits on this branch, adapted the tests and two commit messages, ran the tests here and edited this text; GPT 6.3 Astra reviewed the plan, the patch, both trees and this text; nothing was checked by hand.
