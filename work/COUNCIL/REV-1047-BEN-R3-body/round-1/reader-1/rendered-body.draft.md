On main, `qvm-block ls` slows down with many devices on one backend. qubesd scans running qubes' libvirt XML for each device's frontend. Every dom0 PCI listing reads each device's node XML twice. Listing attachments rereads the qube's domain XML.

The PCI caching is one commit, "ext/pci: cache PCI devices and their attachments", based on Ben's "Cache libvirt device nodes" and "Cache PCI devices" from #855, with Ben as co-author. qubesd caches dom0's PCI device list and each device's node XML string for its lifetime, plus each running qube's PCI attachments. This assumes PCI hotplug is unsupported.

- device-attach, device-detach and domain-shutdown drop the qube's attachment cache. The next listing reads from libvirt, including assignments changed while the qube was halted ([Marek's review on #819](https://github.com/QubesOS/qubes-core-admin/pull/819#discussion_r3537672500)).
- qubesd caches only complete lists and clears both caches on qubes-close.
- No PVH skip: `virt_mode` reports the configured mode, not the running mode.
- Block devices share one `get_device_attachments()` pass per listing. Ben asked to omit his two block commits.
- AdminVM gets a read-only `virt_mode`, as Ben asked. It returns the mode dom0's kernel reports in `/sys/hypervisor/guest_type` ("pv" or "pvh"). Like `start_time`, it caches the first successful read so qubesd reads the file once per process. A failed read returns an empty string and the next read retries.

Domain XML is not cached.

As in other device extensions, changes outside qubesd (virsh, xl) don't invalidate the PCI caches. Ben accepts this.

[collapsed: Testing and verification]

[collapsed: Pooled timing medians (stock, this PR, stock, this PR)]

[collapsed: Required PCI device unassigned from a running qube, then detached (qube name shortened)]

[collapsed: Integration tests]

[collapsed: Unit tests (CI container)]

Builds on QubesOS/qubes-core-admin#855.
Fixes QubesOS/qubes-issues#10569
Fixes QubesOS/qubes-issues#9902

Written with AI assistance: Ben Grande wrote the first version of the PCI caching in #855; Claude Opus 5.5 rebased and extended it and squashed it into one commit with him as co-author; Claude Fable 5.1 wrote the block commit and its tests (16 Dec); Claude Opus 5.5 wrote the other commits and the commit messages of this revision, and ran the tests and benchmarks; Claude Fable 5.1 drafted the changed parts of this text and Claude Opus 5.5 wrote the rest; GPT 6.3 Astra reviewed the plan, the patches and the commit series' shape, and edited this text; nothing was checked by hand.
