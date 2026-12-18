# Facts for two pieces of the PR description of QubesOS/qubes-core-admin#1047

The current description is in body.live.md (as posted). Only two pieces change; everything else stays byte for byte.

## Piece 1: the list item that replaces this one in the visible list "Our changes:"
Current item: `- AdminVM gets a read-only `virt_mode` of "pv", as Ben asked.`

Facts for the new item:
- AdminVM gets a read-only `virt_mode`, as Ben asked (17 Dec: "Add that property to AdminVM.").
- It reports the lowercase value of dom0's `/sys/hypervisor/guest_type`: "pv" today, "pvh"
  once dom0 runs in PVH mode. Each access rereads the file.
- libvirt's Xen driver reports a fixed OS type for Domain-0.
- If the read fails (as in the unit-test container without Xen), the value is empty: qvm-prefs
  prints a blank line, the Admin API answers `default=True type=str ` with no value.
- Ben's review (18 Dec) asked to query it dynamically and not to write "pv" in the docstring.
Keep it as one list item, one or two short sentences, in the style of the other items of that list.

## Piece 2: one short paragraph added to the "Testing and verification" section (inside the bold fold)
Facts (all from the R4.4 lab run of 18 Dec; packages built from this branch):
- On the same R4.4 nested lab (Qubes OS 4.4.1, Xen 4.22.0, Linux 6.18.68, PV dom0), `qvm-prefs dom0 virt_mode` prints
  "pv", and `admin.vm.property.Get` answers `default=True type=str pv`; setting it is refused.
- With `dom0=pvh`, dom0 hung twice probing QEMU's virtio serial device before disk unlock, even with the virtio devices behind the emulated IOMMU. Only the unit test covered PVH.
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

[collapsed: Testing and verification]

[collapsed: Pooled timing medians (stock, this PR, stock, this PR)]

[collapsed: Required PCI device unassigned from a running qube, then detached (qube name shortened)]

[collapsed: Integration tests]

[collapsed: Unit tests (CI container)]

Builds on QubesOS/qubes-core-admin#855.

Written with AI assistance: Ben Grande wrote his two commits; Claude Fable 5.1 wrote the block commits and their tests (16 Dec); Claude Opus 5.5 wrote the other commits of ours, rebased Ben's two commits, ran the tests and the benchmarks; Claude Opus 5.5 wrote this text; GPT 6.3 Astra reviewed the plan, the patches and the tree's shape, and cut this text; nothing was checked by hand.
