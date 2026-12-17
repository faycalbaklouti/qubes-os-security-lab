On main, `qvm-block ls` slows down with many devices on one backend. For each device, it scans running qubes' libvirt XML until it finds the frontend.  Each PCI listing of dom0 reads each device's node XML twice. Each attached-device listing reads every running qube's domain XML.

Ben's "Cache libvirt device nodes" and "Cache PCI devices" from #855 are rebased onto main here. qubesd caches dom0's PCI device list and node data for its lifetime, plus each running qube's attached PCI devices. The commits on top of his:

- A qube's attached list is dropped on device-attach, device-detach and domain-shutdown, so the next listing reads libvirt again. This also covers an assignment changed while the qube was halted ([Marek's review on #819](https://github.com/QubesOS/qubes-core-admin/pull/819#discussion_r3537672500)).
- Only complete lists are cached, and both caches are cleared on qubes-close.
- The PVH check is dropped because `virt_mode` reports the configured mode, not the running mode.
- A cached device keeps its node XML string instead of the libvirt node object.
- All block devices share one `get_device_attachments()` pass per listing. Nothing is cached between listings. Ben's two block commits are left out, as he asked.
- AdminVM gets a read-only `virt_mode` of "pv", as Ben asked.

Domain XML is not cached.

Before merging:

- Ben's two commits got new ids in the rebase and have no signature, so they need yours, Ben. At "Cache PCI devices", four existing PCI unit tests fail until the next commit.
- As in other device extensions, changes outside qubesd (virsh, xl) don't invalidate the PCI caches. Ben accepts this limitation.

[collapsed: Testing and verification]

[collapsed: Timing: pooled medians of the four interleaved sessions (stock, this PR, stock, this PR)]

[collapsed: Required PCI device unassigned from a running qube, then detached (qube name shortened)]

[collapsed: Integration tests]

[collapsed: Unit tests (CI container)]

Builds on QubesOS/qubes-core-admin#855.

Written with AI assistance: Ben Grande wrote his two commits; Claude Fable 5.1 wrote the block commits and their tests (16 Dec); Claude Opus 5.5 wrote the other commits of ours, rebased Ben's two commits, ran the tests and the benchmarks; Claude Opus 5.5 wrote this text; GPT 6.3 Astra reviewed the plan, the patches and the tree's shape, and cut this text; nothing was checked by hand.
