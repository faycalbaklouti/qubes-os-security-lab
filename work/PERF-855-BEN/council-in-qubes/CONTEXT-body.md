# Context for the texts: maintainers' words, verbatim

## ben-grande on ben-grande/qubes-core-admin#1 (17 Dec 10:08 UTC, issuecomment 7802448975)

I am going to reply to this PR on my repository, but note that it is preferable to open it against QubesOS repository, even if just testing, for more eyes to see. Don't respond to me on this repo, respond on the new PR you will create on QubesOS repo, and link and quote our comments there.

Also, in the cases that you are dropping my changes, it is fine to not have a revert commit, when you create the PR to QubesOS repo, don't include my commits that you revert.

> Listing dom0's PCI attachments raises `AttributeError` because the PVH check reads `virt_mode`, which dom0 lacks.

Add that property to AdminVM.

> Xen lacks reliable cache invalidation: the libxl driver in libvirt emits neither device-added nor device-removed events.

Ok, then we can only rely on the handling of the PCI extension to invalidate the cache. If you dropped changes due to that, please restore, given that there qubes events of attaching or detaching devices can be used for updating/invalidating the cache, including recreating the cache on qubesd restart. The libvirt/xen event was just to handle actions outside of qubesd, but we will have to consider that unsupported. It is also not supported by other device extensions, so for me, it is fine. Tag Marek on this comment once you reply to this on QubesOS repo.

> Dropping the block attachment caches and the `blockStats` probe restores the original handlers and `find_unused_frontend`. It also drops the PCI lifetime caches, their attach/detach handlers and the PVH check.

About the `virt_mode` check, see above.


> Each `PCIDevice` stores only its node XML string and reads it once per listing instead of twice. Each block listing builds one `get_device_attachments()` map and discards it afterward, so it needs no invalidation. Domain XML isn't cached. On main, each device scans running qubes for its frontend. A single pass reads each running qube's XML once per listing.

There were some commit messages that said the time saving would be small, and some other messages that said that it was tried on R4.3. When you open the PR in QubesOS repo, include the time difference of `qvm-pci ls` and the same for block devices (generate block devices that are owned by different USB devices, something like 50 block devices), before and after the PR, against R4.4, and always do against R4.4. Include the benchmark in a table in the PR description. It is also fine to include benchmark of individual functions/event handlers.

## ben-grande on QubesOS/qubes-core-admin#855 (2026-12-16T18:31:12Z, issuecomment 7781453270)

After https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/65 finishes, see the events to invalidate the cache.

@faycalbaklouti this PR halted because of my availability and priority. It also isn't finished, and requires unit and integ tests. I also am not completely satisfied with the implementation, I don't like caching the libvirt XMLDesc at all. Do you have proposals for the implementation side? See "TODO" in comments, see commit messages. If you make modifications that reuse my commits, please make separate commits and don't squash with mine (at least at this initial stage), so we can see what differs.

The goal is speeding things up. Provide benchmarks and the method used to benchmark.

## ben-grande on QubesOS/qubes-core-admin#855 (2026-12-16T21:53:23Z, issuecomment 7786986180)

Link the PR here once it is done.

## ben-grande on QubesOS/qubes-core-admin#855 (2026-12-17T10:14:08Z, issuecomment 7802603899)

Replied there, please open the PR against this repo instead, with the instructions given on https://github.com/ben-grande/qubes-core-admin/pull/1.

> qubesd load 	312 XML reads 	26 reads

Related to qubesd restart, but unspecific to this PR, study why does a qubesd restart takes so long, benchmark and open a PR that can help speed up qubesd startup. There are also other points of speed improvements on qubesd, please check if VM classes `__lt__` is slow and how to fix it, this is noticeable when looping `app.domains`.

## marmarek review comment on QubesOS/qubes-core-admin#819 (2026-07-07T15:25:06Z, r3537672500, qubes/ext/pci.py)

This cache will fail by not noticing assign/unassign when VM is not running. Specifically:
1. Assign a device to a VM (or for example take sys-usb with USB controller assigned)
2. Start it, and do `qvm-pci ls` to cache attached devices.
3. Shutdown it
4. Unassign device
5. Start it again

Now the cache has outdated info. The same probably works the other way (with assign in step 4).

## marmarek review comment on QubesOS/qubes-core-admin#819 (2026-07-07T15:26:42Z, r3537683559, qubes/ext/block.py)

Similar comment to PCI - check if the cache is handled properly across restarting a VM with "required" assignments.



# Facts for the PR body: QubesOS/qubes-core-admin, branch faycalbaklouti:device-listing-caches, base main (fb2b66d8)

Every fact below is from the final tree d6eadb98 (head ff658eba), the proof page (PROOF_URL) or the maintainers' own
words. Write only what is marked V in the visible text; T goes in the bold Testing and verification spoiler; F in the
plain folds below it.

## Reader
Ben Grande, who wrote #855 and asked for this PR (17 Dec), and Marek, who merges. Both know the device extensions.
Visible text: what is slow, what the commits do and why, and the two facts that change the merge decision. No Qubes
basics, no test narration in the visible text. Title: "Speed up PCI and block device listings [perf:low]".

## What is slow on main (V)
- A block listing (`admin.vm.device.block.Available`, which `qvm-block ls` calls per qube) looks up the frontend of each
  listed device on its own: `BlockDevice.attachment` reads the libvirt XML of the running qubes one after another
  until it finds the device. With 50 block devices in sys-usb and 8 running qubes, one listing of sys-usb makes 447
  domain XMLDesc calls.
- A PCI listing of dom0 reads each device's node XML twice (two node lookups and two node XMLDesc per device: 93 libvirt
  calls for 23 devices) on every listing, and the attached-device listing reads each running qube's domain XML on every
  call.

## What the commits do (V, short; the diff and the commit messages carry the detail)
- Ben's "Cache libvirt device nodes" and "Cache PCI devices" from #855, rebased onto main: dom0's PCI device list is kept
  with its node data for the life of qubesd, and each running qube's list of attached PCI devices is kept too.
- Our commits on top of his: a qube's attached list is dropped on device-attach, device-detach and domain-shutdown, and
  the next listing reads libvirt again, which also covers an assignment changed while the qube was halted (Marek's
  review on #819, https://github.com/QubesOS/qubes-core-admin/pull/819#discussion_r3537672500); only complete lists
  are cached; both caches are cleared on qubes-close; the PVH check is dropped (virt_mode is the configured mode, not the
  one the qube runs in); a cached device keeps its node XML string, not the libvirt node object.
- Block: one `get_device_attachments()` pass per listing, shared by the listed devices; nothing is kept between
  listings. Ben's two block commits are left out, as he asked.
- AdminVM gets a read-only `virt_mode` "pv", as Ben asked (dom0 runs PV).
- Domain XML is not cached.

## Facts that change the merge decision (V, one clause each)
- Ben's two commits got new ids in the rebase and carry no signature: they need his. At "Cache PCI devices" four
  existing PCI unit tests fail until our next commit.
- Changes made outside qubesd (virsh, xl) don't invalidate the PCI caches, as in the other device extensions; Ben is
  fine with that, and the comment asks Marek.

## Testing and verification spoiler (T)
- Table first. Nested R4.4 system, medians with min-max of 40 timed runs per arm (two interleaved sessions of 20 each;
  restart: 6 runs per arm):
  | | main | this PR |
  |---|---|---|
  | `qvm-block ls`, 50 block devices on 50 USB devices | 1326 ms (1268-1467) | 383 ms (371-406) |
  | `qvm-pci ls`, 23 PCI devices | 946 ms (911-999) | 734 ms (713-793) |
  | qubesd restart until the Admin API answers | 718 ms (702-748) | 665 ms (650-692) |
- The Admin API calls behind them (40 runs per arm): `admin.vm.device.block.Available` of sys-usb 302 ms -> 59 ms;
  `admin.vm.device.pci.Available` of dom0 65 ms -> 0.8 ms; `admin.vm.device.pci.Attached` of all 8 running qubes
  together 12.1 ms -> 2.9 ms. Control, code not changed: `qvm-usb ls` 200 ms -> 201 ms.
- The libvirt calls behind it (in-process, same system): block listing of sys-usb 447 domain XMLDesc on main, 9 with
  this PR; PCI listing of dom0 93 libvirt calls on every listing on main, 47 on the first with this PR and none after;
  qubesd load 144 domain XMLDesc on main, 9 with this PR.
- Where: Qubes OS 4.4.1 (Rdevel) from the signed weekly ISO, updated from rdevel current-testing; qubes-core-dom0
  4.4.1-1.99 (main fb2b66d8), Xen 4.22.0, libvirt 12.8.0. Nested in QEMU/KVM, host KSM off, guest memory not mergeable;
  on hardware the times can differ, the call counts don't. 8 of 16 qubes running; 50 emulated USB storage devices in
  sys-usb, each its own USB device with one disk, 3 attached; 23 PCI devices, 2 attached.
- How: qubes-core-dom0 built from the branch with the repository's spec, installed with rpm, sessions interleaved
  (stock, this PR, stock, this PR); per command 3 untimed and 20 timed runs. Outputs of qvm-block ls, qvm-pci ls and
  qvm-usb ls identical in every session; our build of unmodified main times like the stock package.
- Behaviour, each session: attach, refused second attach, detach and reattach of a block device give the same output;
  qvm-pci ls identical before a qubesd restart and in the first and second listing after it.
- The dropped PVH check, on the same system: a qube in the default mode gets a required PCI device (its virt_mode reads
  "hvm"), starts, and the device is unassigned (virt_mode then reads "pvh"). With only Ben's commits, `qvm-pci ls` of
  the qube is empty while the qube still has the device, and `qvm-pci detach` fails ("pci device 00_08.0 not attached
  to <qube>"). On main and with this PR the device stays listed and the detach is accepted. In this nested lab the
  unplug itself doesn't complete after an accepted detach, on main too (qubesd logs "Device 00_08.0 already
  detached" and the qube keeps the device).
- Integration tests on the same system (qubesd stopped, the tree on PYTHONPATH, a spare NIC as QUBES_TEST_PCIDEV):
  the new test_012_attachments_after_restarts (assignment changed while the qube is halted, attached devices checked
  after each start) passes on main and with this PR and fails with only Ben's two commits ("dom0+00_08.0:... not found
  in []"); the block test TC_10_Attach test_000_attach_reattach passes on main and here; six existing tests of
  TC_00_Devices_PCI fail on main and here alike, all at the chained comparison in assertDeviceIs
  (qubes/tests/integ/devices_pci.py:84, `attached == device in ...`); test_000_list is an expected failure.
- Unit tests (CI container): the device and adminvm modules pass at every commit of ours; the whole suite has the same
  failures on main and here (container environment); the new unit tests fail on main. black, pylint and mypy as on main.
- Not tested: R4.4 on hardware; devices changed outside qubesd; PCI hotplug.
- Proof page: PROOF_URL.

## Decisive lines for the plain folds (F), each fold starts with its command
- Timing fold: the summary lines of the four run44b sessions (`python3 bench44.py --label <arm> ...`), tools only.
- Integration fold: per arm the test lines and the result line.
- Unit fold: the per-commit module results at Ben's "Cache PCI devices" and at our next commit; suite totals of main and
  head.

## Trailer
- "Builds on QubesOS/qubes-core-admin#855."
- One disclosure sentence: Ben Grande wrote his two commits; Claude Fable 5.1 wrote the block commits and their tests
  (16 Dec); Claude Opus 5.5 wrote the other commits of ours, rebased Ben's two commits, ran the tests and the
  benchmarks; Claude Opus 5.5 wrote this text; GPT 6.3 Astra reviewed the plan, the patches and the tree's shape, and cut this
  text; nothing was checked by hand.
