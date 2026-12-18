# Device listing caches for qubes-core-admin #855: proof on Qubes OS R4.4

This page holds the method, the raw results and the patches behind the pull request that builds on
[QubesOS/qubes-core-admin#855](https://github.com/QubesOS/qubes-core-admin/pull/855). It answers Ben Grande's requests
of 17 Dec 2026 ([on ben-grande/qubes-core-admin#1](https://github.com/ben-grande/qubes-core-admin/pull/1#issuecomment-7802448975),
[on #855](https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7802603899)): the time of `qvm-pci ls`
and of a block device listing with about 50 block devices on separate USB devices, before and after the change, on R4.4.

## What changes

| Commit | Author | What it does |
|---|---|---|
| 0001 vm/adminvm: add the virt_mode property | ours | read-only `virt_mode` "pv" for dom0, as Ben asked |
| 0002 Cache libvirt device nodes | Ben Grande | his fe4b39ea from #855, rebased onto main unchanged; we sign it as committer |
| 0003 Cache PCI devices | ours, based on Ben's 47888e0f | his commit rebased onto main, with the conflicts against main's `listDevices("pci")` loop and `UnknownDevice` branch resolved; the message keeps his subject and body and credits his commit |
| 0004 ext/pci: keep the PCI device caches in step with qubes | ours | drop a qube's cached list on attach, detach and shutdown; cache only complete lists; clear on qubes-close; drop the PVH check; live `frontend_domain` again |
| 0005 ext/pci: keep only the node XML of a PCI device | ours | the cached device keeps its node XML string, not the libvirt node object |
| 0006 tests: cover the PCI device caches | ours | unit tests |
| 0007 tests: adapt block fixtures for online libvirt and any port | ours | fixture change, passes on main |
| 0008 ext/block: look attachments up once per device listing | ours | one `get_device_attachments()` pass per listing, shared by the listed devices |
| 0009 tests: cover the attachment lookup of listed block devices | ours | unit tests |
| 0010 tests: check the frontend a listed block device reports | ours | integration test assertions |
| 0011 tests: check PCI attachments after restarts | ours | integration test |

Ben's two block commits ("EXPERIMENTAL Filter block devices to avoid XMLDesc", "Cache block devices") are left out, as
he asked: 0008 replaces them. Rebasing gave his two PCI commits new ids and dropped his signatures. 0002 is otherwise
unchanged, so it keeps him as author, and we sign it as committer. 0003 differs from his 47888e0f by the conflict fixes,
so it is our commit, and its message credits his. The patches are in [patches/](patches/). The logs in `unit/` name the
commit ids from before 18 Dec, when 0003 became our commit. [commits.txt](commits.txt) maps them to the ids on the
branch, and no commit's tree changed.

## Results

Medians of 40 timed runs per arm (two interleaved sessions of 20, run44b), with the minimum and maximum. Times are
wall-clock in dom0 of the nested R4.4 system described below.

| Command | Stock (main fb2b66d8) | This branch (tree d6eadb98) |
|---|---|---|
| `qvm-block ls`, 50 block devices, each on its own USB device | 1326 ms (1268-1467) | 383 ms (371-406) |
| `qvm-pci ls`, 23 PCI devices | 946 ms (911-999) | 734 ms (713-793) |
| `qvm-usb ls`, 50 USB devices (code not changed, control) | 200 ms (194-222) | 201 ms (195-281) |
| qubesd restart until the Admin API answers (6 runs per arm) | 718 ms (702-748) | 665 ms (650-692) |

The Admin API calls behind them, through the qubesd socket the way the client tools call them (40 runs per arm):

| Call | Stock | This branch |
|---|---|---|
| `admin.vm.device.block.Available` of sys-usb (50 devices) | 301.6 ms (285.5-315.2) | 59.1 ms (56.2-65.4) |
| `admin.vm.device.pci.Available` of dom0 (23 devices) | 65.0 ms (58.2-71.5) | 0.8 ms (0.6-1.0) |
| `admin.vm.device.pci.Attached`, all 8 running qubes | 12.1 ms (11.0-12.8) | 2.9 ms (2.5-3.4) |
| `admin.vm.device.usb.Available` of sys-usb (control) | 13.6 ms (12.8-16.2) | 13.9 ms (13.1-16.1) |
| `admin.vm.device.block.Attached` of one qube (control) | 2.1 ms (1.9-3.1) | 2.3 ms (1.9-3.5) |

libvirt calls of the qubesd code paths, counted in-process on a second `qubes.Qubes()` (the same in every session of
an arm):

| Path | Stock | This branch |
|---|---|---|
| block listing of sys-usb (`get_exposed_devices()` and `serialize()`) | 447 domain `XMLDesc`, 647 libvirt calls | 9 domain `XMLDesc`, 13 libvirt calls |
| PCI listing of dom0 | 93 libvirt calls on every listing (46 node lookups, 46 node `XMLDesc`) | 47 on the first listing, 0 after |
| `qubes.Qubes()` load | 144 domain `XMLDesc`, 254 libvirt calls | 9 domain `XMLDesc`, 59 libvirt calls |
| one `get_device_attachments(sys-usb)` pass | 9 domain `XMLDesc`, 3.5-4.9 ms | the same: 9, 4.2 ms |

The last row is the pass a block listing still makes on this branch. A cache of block attachments between listings
would save it. The summaries in `results/` come from the two scripts in `method/`: `summary-run44b.txt` and
`pooled-run44b.txt` cover the four run44b sessions, and `summary-all.txt` covers every session.

## Where it ran

- Release: Qubes OS 4.4.1 (Rdevel), installed from the signed weekly development ISO
  `Qubes-devel.202612061907-x86_64.iso`. Its sha256 is e74fdfb9a4e212b49aa7906cdc2968974dd244bf8d8b580da1121a2e354d7b2a,
  and the Qubes OS Weekly Builds key 9B7E61D3BB70C4B1335CE5B67B72A119CCCA57BB signed it. The system was updated from
  `rdevel/current-testing` on 17 Dec. The stock qubes-core-dom0 is 4.4.1-1.99, built from main fb2b66d8. The other
  versions are python3-qubesadmin 4.4.3-1.68, qubes-usb-proxy-dom0 4.3.8-1.14, libvirt 12.8.0, Xen 4.22.0 and the dom0
  kernel 6.18.68. dom0 runs in PV mode: `xl list -l 0` shows `"type": "pv"`.
- Nested: the whole system ran in a QEMU/KVM virtual machine with 8 vCPUs and 16 GiB (q35, emulated VT-d), on an
  otherwise idle 32-core host. KSM was off on the host, and the guest's memory was not mergeable (QEMU `mem-merge=off`).
  dom0 has no KSM. The times are those of this nested system. On hardware both the absolute times and the gain can
  differ, which is why the libvirt call counts are given too.
- Qubes: 16 qubes, 8 of them running: dom0, sys-net, sys-firewall, sys-usb and four test qubes.
- USB and block devices: sys-usb holds the emulated xHCI controller by PCI passthrough. 50 QEMU `usb-storage` devices
  behind full-speed hubs give it 50 USB devices, each with one 64 MiB disk. So `qvm-block ls` lists 50 block devices,
  each a sub-device of its own USB device, and three of them are attached to test qubes. A lab-only udev rule in sys-usb
  (`method/98-lab-usb-storage.rules`) lets qubes-usb-proxy export the emulated disks. Its own rule skips them, because
  their vendor string is "QEMU".
- PCI devices: dom0 lists 23. The q35 machine has the host bridge, the VGA and three ICH9 functions. The lab adds two
  e1000e NICs, the xHCI controller, three virtio devices (SCSI, console, input) and 12 more emulated devices, 6
  `virtio-rng-pci` and 6 `pci-testdev`, so that the listing isn't trivially small. sys-net's NIC and the controller of
  sys-usb are attached. The second NIC (00_08.0) is free for the PCI tests.

## Method

- Packages: qubes-core-dom0 was built from each branch with the repository's own spec in a Fedora 41 container
  (`method/build-core-dom0-r44.sh`). Its build dependencies came from `rdevel/current-testing`, checked with the devel
  key. Each arm's package was installed with `rpm -Uvh --oldpackage` and qubesd restarted. Afterwards the stock package
  went back from its signed RPM. After every restore, `rpm -V` reports only the mode of the runtime directory
  `/var/run/qubes` (`.M`). `results/SWAP.log` records every swap. Our build of unmodified main is a third arm, to
  show that the build itself changes nothing.
- Sessions ran on one boot, boot_id ec64609f-eb08-4ba8-9ae9-32c8c84d656c. `method/run44.sh` ran stock, an earlier
  revision of this branch (tree f549f1bb, before the last review's removals), our build of main, stock, and the
  earlier revision again. Then `method/run44b.sh` ran stock, this branch (tree d6eadb98), stock, and this branch again.
  The tables use the run44b sessions.
- A first run44b attempt ran twice at once and swapped packages under itself. It was stopped, and its files sit apart
  in `results/void-run44b-doubled/`. None of them is used.
- Host load: `results/host-sar.txt` records the host's CPU use in 10-minute averages. Another workload kept the host 84%
  busy from 16:10 to 16:20 UTC, during the second earlier-revision session. That session's in-process steps and qubesd
  restarts ran 4 to 20 times slower than in the first session of the same package, so they aren't used. During run44b
  the host was 89-94% idle.
- Each session (`method/session44.sh`) runs the same scene setup and then `method/bench44.py`. Every command runs 3
  times untimed, then 20 times timed. The Admin API calls go through the qubesd socket the same way. In-process, the
  qubesd handlers run on a second `qubes.Qubes()` with every libvirt call counted. Three qubesd restarts are timed until
  the Admin API answers. Times are medians with the minimum and maximum of the timed runs.
- Counts: on R4.4 the `qvm-block ls`, `qvm-pci ls` and `qvm-usb ls` output has no header line. So the device counts
  in the session JSON files, taken with `tail -n +2`, are one short. The saved tool outputs list 50 block devices, 50
  USB devices and 23 PCI devices.
- Checks per session (`method/checks44.sh`) save the three listings and a block device's attach, refused second
  attach, detach and reattach. They also list the PCI devices before a qubesd restart and twice after it.
- Integration tests (`method/integ44.sh`) ran with qubesd stopped and each arm's source tree on PYTHONPATH. Every tree
  had the branch's test files. `QUBES_TEST_PCIDEV` named the spare NIC, 00_08.0. They cover the PCI class
  `TC_00_Devices_PCI` and the block test `TC_10_Attach_fedora-44-xfce/test_000_attach_reattach`.
- Unit tests and lint ran in the CI container (`method/unit-qubes.sh`): Fedora 45, Python 3.15.2, pytest 9.1.1, black
  26.12.0, pylint 4.2.0, mypy 2.4.1.

## Integration and unit tests

The integration tests ran on the same system with qubesd stopped and each arm's source tree on PYTHONPATH
(`results/integ-<arm>.log`):

| Test | main (fb2b66d8) | Ben's two commits alone | this branch |
|---|---|---|---|
| `TC_00_Devices_PCI/test_012_attachments_after_restarts` (new) | ok | FAIL: `dom0+00_08.0:0x8086:0x10d3::p020000 not found in []` | ok |
| `TC_10_Attach_fedora-44-xfce/test_000_attach_reattach` (block) | ok | not run | ok |
| the other six tests of `TC_00_Devices_PCI` | FAIL | not run | FAIL |
| `TC_00_Devices_PCI/test_000_list` | expected failure | not run | expected failure |

The new test assigns the spare NIC while its qube is halted, starts the qube, checks the attached devices, then
unassigns it while halted and checks again after the next start (Marek's case on
[#819](https://github.com/QubesOS/qubes-core-admin/pull/819#discussion_r3537672500)). With Ben's commits alone the
attached list of the previous run is kept, so the device is missing after the start that should show it. The six other
PCI tests fail on main and on this branch alike, all at the same line of the existing helper `assertDeviceIs`
(`qubes/tests/integ/devices_pci.py:84`): `self.assertTrue(attached == device in dev_col.get_attached_devices())` is a
chained comparison, which Python reads as `attached == device and device in ...`, so it fails whenever the test sets
`QUBES_TEST_PCIDEV`. The new test checks with `assertIn` and `assertNotIn` instead and doesn't touch the helper.

Unit tests and lint ran in the CI container (`unit/`, `method/unit-qubes.sh`). The device and adminvm modules pass at
every commit except 0003, "Cache PCI devices". There four existing PCI tests fail: the test framework's leak check finds
qubes of a closed app kept alive by the new caches, and the PVH check hides the qube of `test_001_list_attached`, which
has the default mode. The next commit fixes both (`unit/modules-per-commit.log`). The new tests fail on main, pass on
the branch, and fail again with the three fixes reverted (`unit/three-arms.log`). The whole suite has the same 103 failing tests
on main and on the branch (`unit/suite-*.fails`), in modules that need the installed package's entry points or loop
devices (`KeyError: 'testclass'` in `devices.py`, "no such method" in `api_admin.py`, `losetup` failing in the storage
tests). black and pylint are clean, and mypy reports the same three errors as on main.

## The dropped PVH check, live

Ben's "Cache PCI devices" skips the attached-device listing of qubes whose `virt_mode` is "pvh". That is the configured
mode: its default is "hvm" only while a PCI device is assigned. `method/pvhflow44.sh` gives a qube in the default mode
a required PCI device, starts it, unassigns the device (what qubesd asks for before a detach: "You need to unassign
device first") and detaches it (`results/pvhflow-*-t.txt`):

| Step | main | Ben's two commits alone | this branch |
|---|---|---|---|
| `virt_mode` after the unassign | pvh | pvh | pvh |
| `qvm-pci ls <qube>` after the unassign | lists the device | empty | lists the device |
| device seen inside the qube | yes | yes | yes |
| `qvm-pci detach <qube> dom0:00_08.0` | accepted (exit 0) | `pci device 00_08.0 not attached to <qube>` (exit 1) | accepted (exit 0) |

On this system the unplug itself doesn't complete after an accepted detach, on main as well: qubesd logs
"Device 00_08.0 already detached", `xl pci-list` shows nothing and the qube keeps the device for the 30 seconds the
script watches. So this check shows the listing and the refusal, not a finished unplug. `results/pvhflow-ben.txt` and
`results/pvhflow-final.txt` are a first run of the same steps without the 30-second watch.

## Checks that showed nothing

`method/pcilive44.sh` tried `qvm-pci attach` and `qvm-pci detach` on a running HVM qube. R4.4 refuses manual PCI
attach ("pci devices cannot be attached manually", `qubes/devices.py`), so every step exits 1 on every arm
(`results/pcilive-*.txt`); nothing here relies on it. In the second session of the earlier revision the host was busy
(see Method), so its in-process and restart numbers aren't used either.

## Files

- [method/](method/): every script used, with the lab-only settings.
- [results/](results/): one JSON per session with every sample, the tool outputs (`<session>.qvm-*.txt`), the checks
  (`checks-<session>/`), the integration logs, the PVH check, the session logs (`logs/`), `SWAP.log`, `host-sar.txt`,
  the voided attempt (`void-run44b-doubled/`) and the summaries (`summary-run44b.txt`, `pooled-run44b.txt`,
  `summary-all.txt`).
- [unit/](unit/): unit and lint logs.
- [patches/](patches/): the eleven commits.
- [commits.txt](commits.txt): the commit ids before and after 18 Dec, with their trees.
- [review/](review/): the reviews of the plan, the patches and the tree, with the answers to each point.

Written with AI assistance: Ben Grande wrote "Cache libvirt device nodes" and "Cache PCI devices", Claude Fable 5.1 (anthropic/claude-fable-5-1) wrote the block listing commit and its tests on 16 Dec, Claude Opus 5.5 (anthropic/claude-opus-5-5) rebased Ben's two commits, resolved the conflicts in "Cache PCI devices" and wrote its credit paragraph, moved the block commits onto this branch, wrote the other commits, set up the R4.4 system, ran the benchmarks, the integration and unit tests and the PVH check, and wrote this page, and GPT 6.3 Astra (openai/gpt-6.3-astra) reviewed the plan, the patches, the tree's shape and that credit paragraph; no Gemini model took part and nothing was checked by hand.
