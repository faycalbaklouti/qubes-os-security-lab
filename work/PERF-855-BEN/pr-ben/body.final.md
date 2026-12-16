Block detach and reattach fail on your branch. The `device-list-attached:block` cache misses the new attachment, so detach reports none. The map keeps the old frontend, so reattach reports an existing attachment. Listing dom0's PCI attachments raises `AttributeError` because the PVH check reads `virt_mode`, which dom0 lacks. Xen lacks reliable cache invalidation: the libxl driver in libvirt emits neither device-added nor device-removed events.

Dropping the block attachment caches and the `blockStats` probe restores the original handlers and `find_unused_frontend`. It also drops the PCI lifetime caches, their attach/detach handlers and the PVH check. Each `PCIDevice` stores only its node XML string and reads it once per listing instead of twice. Each block listing builds one `get_device_attachments()` map and discards it afterward, so it needs no invalidation. Domain XML isn't cached.

On main, each device scans running qubes for its frontend. A single pass reads each running qube's XML once per listing.

Individual lookups still read every running qube's XML.

<details><summary><strong>Testing and verification</strong></summary>

With the same commits on main and 13 running qubes, listing six block devices went from 63 domain XML reads (`XMLDesc`, about 0.15 ms each) to 13, and loading qubesd from 312 reads to 26. The listing went from 20-35 ms to 5-6 ms in-process, and `qvm-block ls` from the 4.3.53 package went from 402/406 ms to 237 ms median. I didn't retime this older base; the added code is identical. Method, raw numbers and scripts are on the [benchmark page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6c76567eb4986aff96f151ad984fcc3742c46d50/proofs/QubesOS__qubes-core-admin__855-benchmarks/README.md).

I ran `test_000_attach_reattach` with the new assertions on a bare-metal Qubes OS 4.3.2 dom0 with qubes-core-dom0 4.3.53, with qubesd stopped and the branch's code on PYTHONPATH. The installed libvirt templates and extension entry points match your base. Your base and this PR pass; your head fails both detach and reattach. In the CI container, `python3 -m qubes.tests.run` drops from 25 failures on your head to 19 here. The `blockStats` probe caused all six. No new failures. Both new unit tests fail on your base, your head and with both fixes reverted. Black passes on the changed files and pylint scores both modules 10.00/10. Mypy reports the same three errors as on your head. I couldn't test listing a running qube's PCI attachments: no qube here had one. Results, logs, the six patches and the scripts: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/25b4a48048f0885facff7fa2a137a4b1336347a3/proofs/QubesOS__qubes-core-admin__855-ben-branch/README.md

</details>

<details><summary>Integration test in dom0, qubesd stopped</summary>

```
$ PYTHONPATH=<tree> python3 -m qubes.tests.run -v qubes.tests.integ.devices_block/TC_10_Attach_fedora-44-xfce/test_000_attach_reattach
```

Your base:

```
dom0: qubes.tests.integ.devices_block/TC_10_Attach_fedora-44-xfce/test_000_attach_reattach ... ok
Ran 1 test in 20.619s
OK
```

Your head:

```
qubes.exc.DeviceNotAssigned: 'block device loop0 not attached to test-inst-front'
qubes.exc.DeviceAlreadyAttached: 'Device test-inst-back:loop0::0 already attached to test-inst-front'
FAILED (failures=2, errors=2)
```

This PR:

```
dom0: qubes.tests.integ.devices_block/TC_10_Attach_fedora-44-xfce/test_000_attach_reattach ... ok
Ran 1 test in 20.134s
OK
```

</details>

<details><summary>Unit tests in the CI container</summary>

```
$ QUBES_TEST=1 python3 -m qubes.tests.run
```

Your head:

```
Ran 1044 tests in 78.983s
FAILED (failures=25, errors=77, skipped=127, expected failures=3)
```

This PR:

```
Ran 1046 tests in 89.987s
FAILED (failures=19, errors=77, skipped=127, expected failures=3)
```

The two new tests, on this PR:

```
$ python3 -m pytest qubes/tests/devices_block.py::TC_00_Block::test_014_devices_list_attachments qubes/tests/devices_pci.py::TC_10_PCI::test_004_list_reads_node_xml_once_per_listing
2 passed in 0.32s
```

</details>

<details><summary>Timing on main, before and after the same commits</summary>

```
$ PYTHONPATH=<tree> python3 bench.py --label inproc-<arm>-pass<n> --out results --attach-device <backend>:<loop device> --only micro
```

main:

```
block available: dom0=13.73ms/38xml/46lv, backend=35.32ms/63xml/78lv
```

main with these commits:

```
block available: dom0=4.64ms/13xml/16lv, backend=5.9ms/13xml/16lv
```

</details>

Related to QubesOS/qubes-core-admin#855.

Written with AI assistance: Claude Fable 5.1 wrote the six commits, ran the measurements and wrote this text; Claude Opus 5.5 put the commits on this branch, adapted the tests and three commit messages, ran the tests here and edited this text; GPT 6.3 Astra reviewed the plan, the patch and both trees, and reviewed and cut this text; nothing was checked by hand.
