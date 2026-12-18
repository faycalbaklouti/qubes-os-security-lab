# Facts for two pieces of the PR description of QubesOS/qubes-core-admin#1047

The current description is in body.live.md (as posted). Only two pieces change; everything else stays byte for byte.

## Piece 1: the list item that replaces this one in the visible list "Our changes:"
Current item: `- AdminVM gets a read-only `virt_mode` of "pv", as Ben asked.`

Facts for the new item:
- AdminVM gets a read-only `virt_mode`, as Ben asked (17 Dec: "Add that property to AdminVM.").
- Its value is the mode the kernel of dom0 reports in `/sys/hypervisor/guest_type`, lowercased: "pv" today, "pvh"
  once dom0 runs in PVH mode. It is read on each access, with no cache.
- libvirt can't give it: its Xen driver describes Domain-0 with a fixed OS type.
- If that file can't be read (not running on Xen, as in the unit-test container), the value is empty: qvm-prefs
  prints a blank line, the Admin API answers `default=True type=str ` with no value.
- Ben's review (18 Dec) asked to query it dynamically and not to write "pv" in the docstring.
Keep it as one list item, one or two short sentences, in the style of the other items of that list.

## Piece 2: one short paragraph added to the "Testing and verification" section (inside the bold fold)
Facts (all from the R4.4 lab run of 18 Dec; packages built from this branch):
- On the same R4.4 nested lab (Qubes OS 4.4.1, Xen 4.22.0, Linux 6.18.68, PV dom0), `qvm-prefs dom0 virt_mode` prints
  "pv", and `admin.vm.property.Get` answers `default=True type=str pv`; setting it is refused.
- No live PVH result: booted with Xen's `dom0=pvh`, the nested lab's dom0 hangs while probing QEMU's virtio serial device, before the disk unlock (twice, also with the virtio devices behind the emulated IOMMU). PVH is covered by the unit test only, which mocks the file.
- Unit test test_002_property_virt_mode mocks the kernel file for PV, PVH and read errors; it fails on main.
- The `virt_mode` change doesn't touch listing code. On a new boot, the block, PCI and USB listings of this branch
  printed the same output as the previously benchmarked commits, with listing times in the same range (proof page).
Keep it to two or three short sentences, plain, past tense for the runs.On main, `qvm-block ls` slows down with many devices on one backend. qubesd scans running qubes' libvirt XML for each device's frontend. Every dom0 PCI listing reads each device's node XML twice. Listing attachments rereads the qube's domain XML.

Ben's "Cache libvirt device nodes" and "Cache PCI devices" are rebased onto main. qubesd caches dom0's PCI device list and node data for its lifetime, plus each running qube's attached PCI devices. Ben's commit assumes PCI hotplug is unsupported. Our changes:

- device-attach, device-detach and domain-shutdown drop the qube's attachment cache. The next listing reads any assignments changed while the qube was halted from libvirt ([Marek's review on #819](https://github.com/QubesOS/qubes-core-admin/pull/819#discussion_r3537672500)).
- qubesd caches only complete lists and clears both caches on qubes-close.
- Drop the PVH check: `virt_mode` reports the configured mode, not the running mode.
- Devices cache the node XML string, not the libvirt object.
- Block devices share one `get_device_attachments()` pass per listing. Ben asked to omit his two block commits.
- AdminVM gets a read-only `virt_mode` of "pv", as Ben asked.

Domain XML is not cached.

Before merging:

- At "Cache PCI devices", four existing PCI unit tests fail until the next commit.
- As in other device extensions, changes outside qubesd (virsh, xl) don't invalidate the PCI caches. Ben accepts this.

<details><summary><strong>Testing and verification</strong></summary>

| | main | this PR |
|---|---|---|
| `qvm-block ls`, 50 block devices on 50 USB devices | 1326 ms (1268-1467) | 383 ms (371-406) |
| `qvm-pci ls`, 23 PCI devices | 946 ms (911-999) | 734 ms (713-793) |
| qubesd restart until the Admin API answers (6 runs per arm) | 718 ms (702-748) | 665 ms (650-692) |

I tested qubes-core-dom0 builds from main fb2b66d8 and this branch on nested Qubes OS 4.4.1 (Rdevel). 8 of 16 qubes were running. Listing times are medians (min-max) of 40 runs per arm. Hardware can affect timings, not call counts.

Listing sys-usb block devices takes 9 domain XMLDesc calls instead of 447. PCI listings of dom0 drop from 93 libvirt calls each to 47 on the first and none thereafter.

Block, PCI and USB listings and block attach, detach and reattach output match main.

With only Ben's commits, a running qube whose required PCI device is unassigned lists no PCI devices, and `qvm-pci detach` fails. On main and this PR, the device stays listed and the detach is accepted.

The new `test_012_attachments_after_restarts` passes on main and this PR but fails with only Ben's two commits. The same six existing `TC_00_Devices_PCI` tests fail on both.

I didn't test on hardware, with devices changed outside qubesd, or with PCI hotplug.

Logs and full results: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/49dfa04c9d396b0af83c1cc31f9ec9e19789b85c/proofs/QubesOS__qubes-core-admin__855-r44/README.md

</details>

<details><summary>Pooled timing medians (stock, this PR, stock, this PR)</summary>

```
$ python3 summarize44.py results stock-c final-a stock-d final-b
== pooled: median of all timed runs of the arms of a kind, min-max over them
  qvm-pci ls    stock (main): 946 ms (911-999, n=40) | this PR: 734 ms (713-793, n=40)
  qvm-block ls  stock (main): 1326 ms (1268-1467, n=40) | this PR: 383 ms (371-406, n=40)
  qvm-usb ls    stock (main): 200 ms (194-222, n=40) | this PR: 201 ms (195-281, n=40)
  qubesd restart stock (main): 718 ms (702-748, n=6) | this PR: 665 ms (650-692, n=6)
```

</details>

<details><summary>Required PCI device unassigned from a running qube, then detached (qube name shortened)</summary>

```
$ bash pvhflow44.sh <arm>        # only Ben's commits
virt_mode after unassign: pvh
-- attached after unassign:
devices in the qube: 1
Error: 'pci device 00_08.0 not attached to test-pci'
detach rc=1

$ bash pvhflow44.sh <arm>        # this PR (main prints the same)
virt_mode after unassign: pvh
-- attached after unassign:
dom0:00_08.0  Network: Intel Corporation 82574L Gigabit Network Connection  test-pci (attached)
devices in the qube: 1
detach rc=0
```

</details>

<details><summary>Integration tests</summary>

```
$ QUBES_TEST_PCIDEV=00_08.0 PYTHONPATH=<tree> python3 -m qubes.tests.run -v \
    qubes.tests.integ.devices_pci/TC_00_Devices_PCI \
    qubes.tests.integ.devices_block/TC_10_Attach_fedora-44-xfce/test_000_attach_reattach
# main
  Each start lists the assignment changed while the qube was halted. ... ok
dom0: qubes.tests.integ.devices_block/TC_10_Attach_fedora-44-xfce/test_000_attach_reattach ... ok
FAILED (failures=6, expected failures=1)
# this PR
  Each start lists the assignment changed while the qube was halted. ... ok
dom0: qubes.tests.integ.devices_block/TC_10_Attach_fedora-44-xfce/test_000_attach_reattach ... ok
FAILED (failures=6, expected failures=1)
# only Ben's commits, the new test alone
  Each start lists the assignment changed while the qube was halted. ... FAIL
AssertionError: dom0+00_08.0:0x8086:0x10d3::p020000 not found in []
```

All six failures on both branches are at `assertDeviceIs`, `qubes/tests/integ/devices_pci.py:84`.

</details>

<details><summary>Unit tests (CI container)</summary>

```
$ ./run-tests qubes/tests/devices_pci.py qubes/tests/devices_block.py ...   # at each commit
Cache PCI devices: 4 failed, 98 passed, 2 skipped, 21 subtests passed
ext/pci: keep the PCI device caches in step with qubes: 101 passed, 2 skipped, 22 subtests passed
tests: check PCI attachments after restarts: 105 passed, 2 skipped, 22 subtests passed
$ ./run-tests                                                                  # whole suite
main:    103 failed, 983 passed, 126 skipped, 3 xfailed, 36 errors
this PR: 103 failed, 987 passed, 126 skipped, 3 xfailed, 36 errors (the same 103 tests)
```

</details>

Builds on QubesOS/qubes-core-admin#855.

Written with AI assistance: Ben Grande wrote his two commits; Claude Fable 5.1 wrote the block commits and their tests (16 Dec); Claude Opus 5.5 wrote the other commits of ours, rebased Ben's two commits, ran the tests and the benchmarks; Claude Opus 5.5 wrote this text; GPT 6.3 Astra reviewed the plan, the patches and the tree's shape, and cut this text; nothing was checked by hand.
