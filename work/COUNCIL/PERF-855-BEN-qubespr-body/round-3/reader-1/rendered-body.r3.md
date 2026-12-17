On main, `qvm-block ls` slows down with many devices on one backend. For each device, qubesd scans running qubes' libvirt XML until it finds the frontend. Every dom0 PCI listing reads each device's node XML twice. Each listing of attached devices rereads the qube's domain XML.

Ben's "Cache libvirt device nodes" and "Cache PCI devices" from #855 are rebased onto main. qubesd caches dom0's PCI device list and node data for its lifetime, plus each running qube's attached PCI devices. Ben's commit assumes PCI hotplug is unsupported. Our changes:

- device-attach, device-detach and domain-shutdown drop the qube's attachment cache. The next listing rereads libvirt, picking up assignments changed while the qube was halted ([Marek's review on #819](https://github.com/QubesOS/qubes-core-admin/pull/819#discussion_r3537672500)).
- qubesd caches only complete lists and clears both caches on qubes-close.
- Drop the PVH check: `virt_mode` reports the configured mode, not the running mode.
- Cached devices keep the node XML string, not the libvirt node object.
- Block devices share one `get_device_attachments()` pass, discarded after each listing. Ben asked to omit his two block commits.
- AdminVM gets a read-only `virt_mode` of "pv", as Ben asked.

Domain XML is not cached.

Before merging:

- Ben, your two rebased commits have new IDs and need your signature. At "Cache PCI devices", four existing PCI unit tests fail until the next commit.
- As in other device extensions, changes outside qubesd (virsh, xl) don't invalidate the PCI caches. Ben accepts this.

[collapsed: Testing and verification]

[collapsed: Timing: pooled medians of the four interleaved sessions (stock, this PR, stock, this PR)]

[collapsed: Required PCI device unassigned from a running qube, then detached (qube name shortened)]

[collapsed: Integration tests]

[collapsed: Unit tests (CI container)]

Builds on QubesOS/qubes-core-admin#855.

Written with AI assistance: Ben Grande wrote his two commits; Claude Fable 5.1 wrote the block commits and their tests (16 Dec); Claude Opus 5.5 wrote the other commits of ours, rebased Ben's two commits, ran the tests and the benchmarks; Claude Opus 5.5 wrote this text; GPT 6.3 Astra reviewed the plan, the patches and the tree's shape, and cut this text; nothing was checked by hand.
