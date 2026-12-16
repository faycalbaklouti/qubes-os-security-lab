# Device listing speed in qubesd: benchmarks and a prototype for QubesOS/qubes-core-admin#855

ben-grande asked on [#855](https://github.com/QubesOS/qubes-core-admin/pull/855) for implementation proposals that
avoid caching the libvirt domain XML, with benchmarks and the method used. This page holds the method, the raw numbers
and the patches. The branch tested is ben's four commits rebased on `main` fb2b66d8, then six commits of ours. Its head is
`0702f8f23782303be14c3fedf4e6ae589f16b77f` and its tree `762728120ed73dd45d79145ed41321595c895965` (`patches/`).

## Result in one paragraph

One `virDomain.XMLDesc()` costs 0.15 ms on this host, parsing it 0.02 ms. What costs is the number of calls.
Listing the six block devices of one backend qube made 63 domain XML reads on `main`, because the attachment lookup
reads the XML of running qube after running qube for every device it serializes. Listing dom0's 23 PCI devices made
two node-device lookups and two node XML reads per device. The prototype builds the block attachment map once per
listing with the pass the extension already has, and keeps ben's node-XML memo per `PCIDevice` object. No state
outlives a request. In-process, against the live libvirt, the six-device listing went from 20-52 ms with 63-66 reads
to 5-10 ms with 13-14 reads, and the PCI listing from 46-89 ms to 22-45 ms. On the installed package `qvm-block ls`
went from 402/406 ms to 237 ms in a quiet run and from 659/633 ms to 370 ms in a busier run. The listings' outputs
are identical. The per-qube `Attached` handlers that #855 caches cost 0.2-1 ms each, so those caches are not worth
their invalidation. libvirt on Xen cannot provide that invalidation anyway: the libxl driver emits no device-added or
device-removed events.

## Environment

- A bare-metal Qubes OS 4.3.2 host with 6 CPUs in dom0 and 32 GB of RAM, KSM off (`/sys/kernel/mm/ksm/run` = 0),
  boot_id `7824a2b8-eb42-41a8-83e8-a7c58072aefd`.
- dom0 packages: qubes-core-dom0 4.3.53-1, qubes-core-admin-client 4.3.36-1, libvirt-daemon 10.5.0-3, python3-libvirt
  10.5.0-3, python3-lxml 5.3.2-1, qubes-usb-proxy-dom0 4.3.6-1, xen-hypervisor 4.19.6-7; kernel 6.18.66-2.qubes;
  Xen 4.19.6.
- Scale, set up by `method/setup.sh`: 23-24 qubes defined and 13-14 running. The running ones are dom0, the default
  template, two qubes of other work, one throwaway backend qube exposing six loop-backed block devices, and eight
  throwaway frontends; the second run also has a throwaway net qube. dom0 exposes two loop devices and its NVMe disk.
  Four devices are attached: the backend's `loop0`, `loop1` and `loop2` to frontends 1 to 3, dom0's `loop11` to
  frontend 4. 22-23 PCI devices. The backend plays the role of a sys-usb with six block devices and the frontends are
  ordinary work qubes. The raw logs and JSON files use the host's throwaway qube names; this page calls them the
  backend, frontend 1 to 8 and the net qube.
- The host is shared with other test work; the second shipped-package run (20:37-20:43 UTC) happened while another
  job was active, which is why every arm of that run is slower than the first.

## Method

Everything is in `method/`. Each timed step runs 3 times untimed, then 10 times timed; tables show the median with
min-max in brackets (`bench.py`, `summarize.py`).

1. `tools`: wall clock of `qvm-block ls`, `qvm-pci ls`, `qvm-usb ls` (subprocess, output discarded).
2. `api`: each Admin API device call per qube (`admin.vm.device.<class>.Attached/Available/Assigned`), through the
   qubesd socket with `qubesadmin.Qubes().qubesd_call()`, like the client tools; the table sums the per-qube medians.
3. `attach`: `qvm-block attach` and `detach` of a spare device, 13 cycles, the last 10 timed.
4. `micro`: in one Python process, 100 timed `XMLDesc()` per running domain, 100 lxml parses, 100 reads of each
   domain's `/libxl/<domid>/device/vbd` xenstore records and of all domains', `listDevices("pci")` and
   `nodeDeviceLookupByName().XMLDesc()`; then the qubesd device handlers themselves, run in-process on a read-only
   `qubes.Qubes()` of the host's `qubes.xml` with the libvirt bindings wrapped to count every call (`XMLDesc`,
   `isActive`, `lookupByUUID`, node device lookups): `get_attached_devices()` per qube, `get_exposed_devices()` plus
   `serialize()` per backend (what `Available` does), `get_device_attachments()`, the PCI listing, and `qubes.Qubes()`
   load. Three code trees go on `PYTHONPATH` in turn: `main` fb2b66d8, #855 rebased on main (`ben-rebased`), and the
   prototype; two interleaved passes per set (`inproc_arms.sh`, `inproc_arms2.sh`). cProfile output of the stock
   package's paths is in `baseline-profile.json`.
5. `restart`: `systemctl restart qubesd` until `qvm-ls` answers, 3 times.
6. Shipped package: `session.sh` installs the backported RPM with `rpm -Uvh --oldpackage`, restarts qubesd, runs steps
   1-5 and `checks.sh`, then restores the signed stock RPM and checks `rpm -V`; arms interleaved stock, patched, stock
   (`arms.sh`, `arms2.sh`). The RPMs were built from the backport branch with the repository's own spec
   (`build-core-dom0.sh`; `rpm-p855b-SHA256SUMS.txt`, source commit 2145e2a0, which is the final tree's four
   commits cherry-picked onto v4.3.53; `rpm-p855-*` is the earlier build of the pre-review tree with the same listing
   code).
7. `checks.sh` records, per arm, the outputs of the three listing commands and of the Admin API calls, an
   attach/second attach/detach cycle, an attachment made through libvirt outside qubesd (`virsh attach-disk`), a
   backend shutdown and restart, and the qubesd journal (`results/checks/`).
8. Integration test `qubes.tests.integ.devices_block TC_10_Attach` (fedora-44-xfce) with qubesd stopped, on the stock
   package and on the patched package (`integ.sh`, `integ-run.sh`; the host has no default net qube, which the test
   framework's cleanup needs, so a throwaway one is named in the test-only `qubes-class-test.xml` for the duration).
9. Unit tests in the repository's CI container (`python3 -m pytest qubes/tests`), whole suite on `main` and on the
   prototype; the device modules, with the new tests run before and after the fix.

## Results

### In-process, against the live libvirt (median ms per call; XML reads / libvirt calls per call; two passes)

Passes 3 and 4, final tree 76272812, 14 running qubes:

| path | main | prototype |
|---|---|---|
| block Available, backend with 6 devices | 52.5/33.7; 66 / 78 | 10.2/6.3; 14 / 16 |
| block Available, dom0 with 3 devices | 19.9/24.6; 40 / 46 | 12.4/8.5; 14 / 16 |
| block Attached, one qube | 0.6/0.4; 1 / 1 | 0.8/0.4; 1 / 1 |
| get_device_attachments(backend), the pass run on every QubesDB change | 3.7/10.8; 14 / 16 | 6.0/7.0; 14 / 16 |
| pci Available, dom0 with 23 devices | 89.1/67.5; 0 / 93 | 41.5/45.0; 0 / 47 |
| pci Attached, one qube | 0.2/0.4; 1 / 1 | 1.0/0.5; 1 / 1 |
| `qubes.Qubes()` load, domain-load for every qube | 477/450; 336 / 445 | 357/285; 28 / 93 |

Passes 1 and 2, pre-review tree 3138eef7 (same listing code), 13 running qubes, quieter host:

| path | main | prototype |
|---|---|---|
| block Available, backend with 6 devices | 35.3/20.1; 63 / 78 | 5.9/5.4; 13 / 16 |
| block Available, dom0 with 3 devices | 13.7/17.4; 38 / 46 | 4.6/7.5; 13 / 16 |
| block Attached, one qube | 0.4/0.4; 1 / 1 | 0.4/0.9; 1 / 1 |
| get_device_attachments(backend) | 3.6/5.0; 13 / 16 | 3.6/4.5; 13 / 16 |
| pci Available, dom0 with 23 devices | 46.3/49.2; 0 / 93 | 22.1/23.2; 0 / 47 |
| pci Attached, one qube | 0.3/0.3; 1 / 1 | 0.2/0.2; 1 / 1 |
| `qubes.Qubes()` load | 342/341; 312 / 445 | 304/255; 26 / 93 |

#855 rebased on main, same runs (`logs/inproc-ben-rebased-pass*.log`): block Available unchanged (63-66 and 38-40
reads, 12-44 ms), load 13-14 reads; the run stopped in the PCI attached listing of dom0 with
`AttributeError: 'AdminVM' object has no attribute 'virt_mode'` (the draft's pvh check runs on dom0), so it has no PCI
numbers and `qvm-pci ls` would fail on it.

Single calls: `virDomain.XMLDesc()` 0.15 ms quiet, 0.24 ms busy (XML 2.3-2.8 kB); lxml parse 0.02 ms; xenstore
`/libxl/<domid>/device/vbd` records of one qube 0.95 ms and of all 13-14 domains 10-14 ms (every key is one xenstored
round trip, five keys per disk); `nodeDeviceLookupByName().XMLDesc()` 0.7 ms. The 78 libvirt calls of a six-device
listing on main are 63 `XMLDesc` plus `lookupByUUID` and `isActive` calls; the extra calls are the same on both trees.

### Shipped package, interleaved arms (median ms, min-max; 3 warm-up + 10 timed runs)

Run 2, build p855b of the final tree, 14 running qubes, host busy with another job:

| what | stock-c | patched-final | stock-d |
|---|---|---|---|
| `qvm-block ls` wall clock | 659 (515-736) | 370 (277-498) | 633 (569-725) |
| `qvm-pci ls` wall clock | 448 (390-533) | 424 (322-513) | 396 (369-543) |
| `qvm-usb ls` wall clock | 414 (348-436) | 434 (322-450) | 382 (297-440) |
| `admin.vm.device.block.Available`, sum of per-qube medians | 134.9 | 54.8 | 123.4 |
| `admin.vm.device.block.Attached`, sum of per-qube medians | 26.3 | 18.2 | 26.5 |
| `admin.vm.device.pci.Available`, sum of per-qube medians | 151.9 | 133.1 | 146.4 |
| `admin.vm.device.pci.Attached`, sum of per-qube medians | 15.1 | 18.2 | 16.4 |
| `qvm-block attach` | 282 (180-333) | 214 (184-252) | 284 (202-385) |
| `qvm-block detach` | 233 (177-298) | 218 (165-264) | 279 (215-312) |
| qubesd restart until the Admin API answers (3 runs) | 1477 (1472-1526) | 1128 (1095-1129) | 1383 (1309-1590) |

Run 1, build p855 of the pre-review tree (same listing code), 13 running qubes, quiet host:

| what | stock-a | patched | stock-b |
|---|---|---|---|
| `qvm-block ls` wall clock | 402 (367-428) | 237 (217-270) | 406 (382-436) |
| `qvm-pci ls` wall clock | 343 (309-393) | 321 (282-371) | 366 (305-443) |
| `qvm-usb ls` wall clock | 253 (227-271) | 260 (229-272) | 264 (229-277) |
| `admin.vm.device.block.Available`, sum of per-qube medians | 74.8 | 32.1 | 77.4 |
| `admin.vm.device.block.Attached`, sum of per-qube medians | 17.2 | 15.9 | 16.6 |
| `admin.vm.device.pci.Available`, sum of per-qube medians | 128.1 | 99.0 | 121.0 |
| `admin.vm.device.pci.Attached`, sum of per-qube medians | 11.1 | 13.7 | 10.8 |
| `qvm-block attach` | 182 (168-207) | 147 (138-181) | 185 (168-234) |
| `qvm-block detach` | 171 (154-202) | 135 (126-160) | 167 (156-200) |
| qubesd restart until the Admin API answers (3 runs) | 1112 (1045-1130) | 912 (843-913) | 1088 (1043-1158) |

The 4.3.53 package has no cache of the libvirt domain state (`is_running()` calls `isActive()` every time), which
`main` has since bec21370, so the stock arms carry an `isActive` storm inside `attachment` that `main` no longer has;
the in-process tables above measure `main` itself. The PCI listing of 4.3.53 still enumerates with `listAllDevices()`
plus `listCaps()` per device (replaced on `main` by #852), which the backport does not touch, so `qvm-pci ls` gains
less on 4.3.53 than the in-process `main` numbers show.

Where the rest of a listing goes (`client-overhead.json`, stock package, quiet host): `python3 -c pass` 17 ms,
`import qubesadmin.tools.qvm_device` 67 ms, `qvm-ls --raw-list` 103 ms, `qvm-usb ls` 261 ms with 0.5 ms of Admin API
time. The qvm-device tool asks `Attached` and `Available` of every qube and `Available` with a port argument for each
attachment it prints, so a listing is mostly the client's own round trips once the server side is small.

### Outputs and functional checks (`results/checks/`)

Between every stock and patched arm the outputs of `qvm-block ls`, `qvm-pci ls`, `qvm-usb ls`, of `Attached` for every
running qube and of `Available` are identical, apart from the order of the `vendor`/`product`/`name` properties in
serialized lines, which `DeviceInfo.serialize()` takes from a Python set and which also varies between two stock runs.
On the patched package: attach, a second attach refused with "already attached", detach, and `/dev/xvdi` appearing and
disappearing in the frontend (`attach-detach.txt`); a disk attached through libvirt outside qubesd with `virsh
attach-disk` is listed with its frontend and `frontend-dev=xvdk`, and gone after `virsh detach-disk` (`virsh-attach.txt`);
shutting the backend down removes its six devices from the listing and from the frontend's `Attached` list, and a
restart exposes them again (`backend-shutdown.txt`); the qubesd journal shows the same four `socket.send()` warnings and
one `webcam` protocol warning from the client as the stock arms (`journal-errors.txt`).

### Tests

- Unit tests, repository CI container (Fedora 41, `python3 -m pytest`): `qubes/tests/devices_block.py` and
  `devices_pci.py`: 80 pass on `main`, 82 on the prototype. The new tests: `test_014_devices_list_attachments`
  fails before the fix commit (`6 != 1` XML reads for dom0) and passes with it; `test_004_list_reads_node_xml_once_per_listing`
  fails on `main` (two lookups per device) and on #855 rebased (its `_all_devices` list) and passes on the prototype;
  the extension of `test_000_device_get` (same object re-read after the frontend's XML changes) and the no-read
  assertion of `test_011` pass on `main` and on the prototype. #855 rebased on main alone fails 11 of the 80 existing
  device tests.
- Whole suite without the integration modules: `main` 983 passed, 103 failed, 36 errors; prototype 985 passed, the
  same 103 failures and 36 errors (`unit-tests/`): all in `storage_reflink`, `storage_file`, `devices.py` (LVM, loop
  devices and `qubes.devices` entry points in the container) and `selftest`; the failure sets are identical.
- black `-l80`, pylint (10.00/10 on the two changed modules) and mypy: mypy reports one pre-existing error in
  `qubes/ext/pci.py` (`unsupported_devices_warned` needs a type annotation) on `main` and on the prototype alike.
- Integration test `qubes.tests.integ.devices_block/TC_10_Attach_fedora-44-xfce/test_000_attach_reattach`, qubesd
  stopped, in dom0 (`logs/integ-*.log`): stock 4.3.53 `OK` in 23.7 s; patched package, whose test module carries the new
  assertions in the attach, detach and reattach subtests, `OK` in 23.1 s. A first attempt without a default net qube
  failed in the framework's cleanup (`self.app.default_netvm.name` on `None`) on stock and patched alike
  (`logs/integ-stock-test000.log`); the framework needs one, so the second attempt names a throwaway net qube in the
  test-only `qubes-class-test.xml`.

### Must keep working, checked on the patched package

Listing outputs identical; attach, refused second attach, detach; an attachment made through libvirt outside qubesd
is listed; backend shutdown detaches and restart re-exposes; qubesd restart with attachments present; qubesd journal
unchanged; the integration test passes.

### Not covered

- No PCI device was attached to a qube on this host (it needs a free device and an HVM qube on a shared machine), so the
  `device-list-attached:pci` path with real hostdevs is covered by the unit tests and by the unchanged empty listings
  only.
- 4.3.53 lacks main's libvirt-state cache and #852's PCI enumeration, so the shipped-package numbers are not those of
  `main`; the in-process tables are.
- The device widget was not timed; it uses the same Admin API calls.

## The branch

`patches/0001-0004` are ben's commits rebased on `main` (two conflicts resolved, authorship kept). Ours:

| commit | what |
|---|---|
| 0005 ext/block: drop the attachment caches and blockStats probe | restores main's handlers and `find_unused_frontend` |
| 0006 ext/pci: drop the lifetime device caches | removes `_all_devices`, `_attached`, `_all_attached`, the attach/detach handlers and the pvh check; keeps the node-XML memo as a string |
| 0007 tests: block device fixtures with libvirt online and any port | fixture only |
| 0008 ext/block: look attachments up once per device listing | the per-listing map |
| 0009 tests: cover the attachment lookup of listed devices | unit tests |
| 0010 tests: check the frontend a listed block device reports | integration assertions |

Diff against `main`: `qubes/ext/block.py` +40 -30, `qubes/ext/pci.py` +15 -18, tests +126 -5.

Written with AI assistance: Claude Fable 5.1 (anthropic/claude-fable-5-1) read the code, wrote the benchmark scripts, ran the measurements, wrote the plan, the prototype, its tests, the commit messages, this page and the comment, and GPT 6.3 Astra (openai/gpt-6.3-astra) critiqued the plan and the patch, reviewed the final tree and ran the cut-only check of the comment; nothing was checked by hand.
