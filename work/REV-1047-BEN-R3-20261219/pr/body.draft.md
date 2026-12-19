On main, `qvm-block ls` slows down with many devices on one backend. qubesd scans running qubes' libvirt XML for each device's frontend. Every dom0 PCI listing reads each device's node XML twice. Listing attachments rereads the qube's domain XML.

The PCI caching is one commit, "ext/pci: cache PCI devices and their attachments", based on Ben's "Cache libvirt device nodes" and "Cache PCI devices" from #855, with Ben as co-author. For the life of its process, qubesd caches the PCI device list of dom0 and the node XML string of each device, plus the attached PCI devices of each running qube. This assumes PCI hotplug is unsupported.

- device-attach, device-detach and domain-shutdown drop the qube's attachment cache. The next listing reads any assignments changed while the qube was halted from libvirt ([Marek's review on #819](https://github.com/QubesOS/qubes-core-admin/pull/819#discussion_r3537672500)).
- qubesd caches only complete lists and clears both caches on qubes-close.
- No PVH skip: `virt_mode` reports the configured mode, not the running mode.
- Block devices share one `get_device_attachments()` pass per listing. Ben asked to omit his two block commits.
- AdminVM gets a read-only `virt_mode`, as Ben asked. It returns the mode dom0's kernel reports in `/sys/hypervisor/guest_type` ("pv" or "pvh"). Like `start_time`, it caches the first successful read so qubesd reads the file once per process. A failed read returns an empty string and the next read retries.

Domain XML is not cached.

As in other device extensions, changes outside qubesd (virsh, xl) don't invalidate the PCI caches. Ben accepts this.

<details><summary><strong>Testing and verification</strong></summary>

| | main | this PR |
|---|---|---|
| `qvm-block ls`, 50 block devices on 50 USB devices | 1326 ms (1268-1467) | 383 ms (371-406) |
| `qvm-pci ls`, 23 PCI devices | 946 ms (911-999) | 734 ms (713-793) |
| qubesd restart until the Admin API answers (6 runs per arm) | 718 ms (702-748) | 665 ms (650-692) |

I tested qubes-core-dom0 builds from main fb2b66d8 and this branch on nested Qubes OS 4.4.1 (Rdevel). 8 of 16 qubes were running. Listing times are medians (min-max) of 40 runs per arm. Hardware can affect timings, not call counts.

Listing sys-usb block devices takes 9 domain XMLDesc calls instead of 447. PCI listings of dom0 drop from 93 libvirt calls each to 47 on the first and none thereafter.

The numbers above are later listings: that benchmark ran one untimed listing and three warm-ups after each restart before the timed runs. The table below comes from a new run on 19 Dec on the same setup with more qubes and a busier host, so compare within one table, not across them.

| Running qubes | Listing | main, creating cache | main, with cache | this PR, creating cache | this PR, with cache |
|---|---|---|---|---|---|
| 8 | `qvm-block ls` | 1961 ms (1896-2061) | 1940 ms (1862-2549) | 370 ms (346-441) | 347 ms (332-368) |
| 8 | `qvm-pci ls` | 1014 ms (966-1092) | 991 ms (960-1124) | 838 ms (796-897) | 772 ms (732-875) |
| 10 | `qvm-block ls` | 2103 ms (2012-2236) | 2047 ms (1955-2135) | 365 ms (346-400) | 349 ms (327-380) |
| 10 | `qvm-pci ls` | 997 ms (963-1098) | 968 ms (929-1118) | 814 ms (784-839) | 754 ms (736-852) |
| 20 | `qvm-block ls` | 3700 ms (3513-3836) | 3641 ms (3517-3835) | 521 ms (453-574) | 492 ms (437-522) |
| 20 | `qvm-pci ls` | 1130 ms (1084-1169) | 1106 ms (1057-1138) | 910 ms (886-957) | 813 ms (785-834) |
| 30 | `qvm-block ls` | 7581 ms (6654-7893) | 7724 ms (6952-7925) | 886 ms (773-1044) | 944 ms (688-1060) |
| 30 | `qvm-pci ls` | 1415 ms (1369-1904) | 1400 ms (1328-1461) | 1013 ms (982-1140) | 880 ms (848-901) |

"Creating cache" is the first listing after a qubesd restart, 5 s after the Admin API answered, 20 restarts per build and qube count. "With cache" is 20 later listings after each of two restarts, 40 in all. Medians, min-max in brackets. Each block listing builds its own attachment map, and main has no PCI cache, so in those cases the two columns just compare the first listing with later ones.

On this branch, creating the PCI cache costs 60-130 ms on the first listing; on main, first and later listings take the same time. `qvm-block ls` on main grows from 1.96 s with 8 running qubes to 7.6 s with 30; on this branch from 0.37 s to 0.89 s. `qvm-pci ls` grows less: main 1.0 to 1.4 s, this branch 0.77 to 0.88 s with cache.

The extra running qubes are standalone HVM qubes without an OS (128 MiB, no net qube) that wait at the firmware screen. 38 qubes are defined at every count. Counts include dom0 and not the device-model stubdomains. Host KSM off, as before. Every run gave the same `qvm-block ls` and `qvm-pci ls` output on both builds ([logs](PROOF_URL)).

qubesd restart until the Admin API answers, 42 restarts per build and qube count:

| Running qubes | main | this PR |
|---|---|---|
| 8 | 1025 ms (983-1183) | 724 ms (680-846) |
| 10 | 1044 ms (999-1143) | 706 ms (663-740) |
| 20 | 1430 ms (1349-1558) | 809 ms (768-847) |
| 30 | 2263 ms (1957-2388) | 963 ms (904-1022) |

With 30 running qubes, I ran `qvm-block attach` and `qvm-block detach` of a USB storage device of sys-usb to a qube, 6 cycles per build (3 per start, two starts per build). Attach: main 2558 ms (2398-2832), this branch 745 ms (606-934). Detach: main 4200 ms (3148-5326), this branch 2647 ms (1701-3540). I compared the longest concurrent `qvm-ls` call during attach and detach with idle calls on the same build: idle at most 165 ms on both; during attach and detach at most 3335 ms on main and 3209 ms on this branch. So this check doesn't show a shorter stall for other clients. I didn't test `qvm-usb attach` or GUI responsiveness: the USB proxy listed no devices in this boot. Longer attach series crashed the qube's kernel (a `xen-blkfront` BUG) on main, so each build got only short series.

Block, PCI and USB listings and block attach, detach and reattach output match main.

With only Ben's commits, a running qube whose required PCI device is unassigned lists no PCI devices, and `qvm-pci detach` fails. On main and this PR, the device stays listed and the detach is accepted.

The new `test_012_attachments_after_restarts` passes on main and this PR but fails with only Ben's two commits. The same six existing `TC_00_Devices_PCI` tests fail on both.

`qvm-prefs dom0 virt_mode` printed "pv" and `admin.vm.property.Get` answered `default=True type=str pv`. Writes were refused. With `dom0=pvh`, nested dom0 hung before disk unlock, so only the new unit test covers "pvh"; that test fails on main. On the same boot, block, PCI and USB listings matched the benchmarked commits' output and took about as long ([logs](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f1b58ab6999c5dc76ea6d018e50a48a06216e18b/proofs/QubesOS__qubes-core-admin__1047-virt-mode/README.md)). Over seven `virt_mode` reads, an audit watch showed qubesd opened `/sys/hypervisor/guest_type` seven times on the previous head and once on this branch ([logs](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5712a9cb856bd6e5145a897b82d7e42d566825cc/proofs/QubesOS__qubes-core-admin__1047-virt-mode-cache/README.md)).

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
$ python3 -m pytest qubes/tests/devices_block.py qubes/tests/devices_pci.py qubes/tests/vm/adminvm.py   # at each commit
main: 101 passed, 2 skipped, 22 subtests passed
ext/pci: cache PCI devices and their attachments: 103 passed, 2 skipped, 24 subtests passed
tests: check PCI attachments after restarts: 107 passed, 2 skipped, 24 subtests passed
$ ./run-tests                                                                  # whole suite
main:    103 failed, 983 passed, 126 skipped, 3 xfailed, 36 errors
this PR: 103 failed, 989 passed, 126 skipped, 3 xfailed, 36 errors (the same 103 tests)
```

</details>

Builds on QubesOS/qubes-core-admin#855.
Fixes QubesOS/qubes-issues#10569
Fixes QubesOS/qubes-issues#9902

Written with AI assistance: Ben Grande wrote the first version of the PCI caching in #855; Claude Opus 5.5 rebased and extended it and squashed it into one commit with him as co-author; Claude Fable 5.1 wrote the block commit and its tests (16 Dec); Claude Opus 5.5 wrote the other commits and the commit messages of this revision, and ran the tests and benchmarks; Claude Fable 5.1 drafted the changed parts of this text and Claude Opus 5.5 wrote the rest; GPT 6.3 Astra reviewed the plan, the patches and the commit series' shape, and edited this text; nothing was checked by hand.
