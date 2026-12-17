On main, `qvm-block ls` gets slow when a backend has many devices. For each listed device, the block extension reads the libvirt XML of the running qubes one after another until it finds the frontend. With 50 block devices in sys-usb and 8 running qubes, one listing of sys-usb makes 447 domain XMLDesc calls. PCI listings also redo work on every call. A listing of dom0 reads each device's node XML twice, and the attached-device listing reads the domain XML of each running qube.

Ben's "Cache libvirt device nodes" and "Cache PCI devices" from #855 are rebased onto main here. With them, qubesd keeps dom0's PCI device list and its node data for as long as it runs. It also keeps each running qube's list of attached PCI devices. The commits on top of his do the following:

- A qube's attached list is dropped on device-attach, device-detach and domain-shutdown, so the next listing reads libvirt again. This also covers an assignment changed while the qube was halted ([Marek's review on #819](https://github.com/QubesOS/qubes-core-admin/pull/819#discussion_r3537672500)).
- Only complete lists are cached, and both caches are cleared on qubes-close.
- The PVH check is dropped, because virt_mode is the configured mode and not the one the qube runs in.
- A cached device keeps its node XML string instead of the libvirt node object.
- A block listing makes one `get_device_attachments()` pass, and all listed devices share it. Nothing is kept between listings. Ben's two block commits are left out, as he asked.
- AdminVM gets a read-only `virt_mode` of "pv", as Ben asked.

Domain XML is not cached.

Two things need a decision before merge:

- Ben's two commits got new ids in the rebase and have no signature, so they need yours, Ben. At "Cache PCI devices", four existing PCI unit tests fail until the next commit.
- Changes made outside qubesd (virsh, xl) don't invalidate the PCI caches. The other device extensions work the same way, and Ben is fine with that.

<details><summary><strong>Testing and verification</strong></summary>

| | main | this PR |
|---|---|---|
| `qvm-block ls`, 50 block devices on 50 USB devices | 1326 ms (1268-1467) | 383 ms (371-406) |
| `qvm-pci ls`, 23 PCI devices | 946 ms (911-999) | 734 ms (713-793) |
| qubesd restart until the Admin API answers (6 runs per arm) | 718 ms (702-748) | 665 ms (650-692) |

I ran this on a nested Qubes OS 4.4.1 (Rdevel) system. qubes-core-dom0 was built from main fb2b66d8 and from this branch. 8 of 16 qubes were running. The table shows medians with min-max of 40 runs per arm. On hardware the times can differ, but the call counts don't.

With this PR, a block listing of sys-usb makes 9 domain XMLDesc calls instead of 447. A PCI listing of dom0 makes 47 libvirt calls the first time and none after, where main makes 93 every time.

The output of `qvm-block ls`, `qvm-pci ls` and `qvm-usb ls` is identical on main and with this PR. Attaching, detaching and reattaching a block device also gives the same output.

With only Ben's commits, a running qube whose required PCI device is unassigned lists no PCI devices, and `qvm-pci detach` fails. On main and with this PR, the device stays listed and the detach is accepted.

The new integration test test_012_attachments_after_restarts passes on main and with this PR, and it fails with only Ben's two commits. Six existing TC_00_Devices_PCI tests fail on main and here alike.

I didn't test on hardware, with devices changed outside qubesd, or with PCI hotplug.

Logs and full results: PROOF_URL

</details>

<details><summary>Timing: pooled medians of the four interleaved sessions (stock, this PR, stock, this PR)</summary>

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

The six failures on main and here are all at `assertDeviceIs`, `qubes/tests/integ/devices_pci.py:84`.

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
