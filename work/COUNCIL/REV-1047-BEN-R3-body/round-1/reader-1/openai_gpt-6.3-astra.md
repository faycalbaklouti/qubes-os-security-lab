1. This speeds up block and PCI device listings by avoiding repeated libvirt XML reads. It also gives AdminVM a read-only `virt_mode` property that reports how dom0 is running.

2. Users with many block devices on one backend get slow `qvm-block ls` output on main. PCI listings also read each device's node XML twice and repeatedly fetch domain XML to find attachments. The impact of the missing AdminVM property is not stated.

3. Block listings collect attachments in one pass. qubesd caches dom0's PCI inventory and node XML for its lifetime, and each running qube's PCI attachments until attach, detach or shutdown. AdminVM caches the first successful read of the kernel's guest type and retries failed reads.

4. PCI hotplug is assumed unsupported, so the inventory can be reused. Invalidating attachments separately lets qubesd pick up changes made while a qube was halted. Skipping PVH qubes would be unreliable because their configured mode can differ from their running mode. Why AdminVM needs `virt_mode` in this PR is not stated.

5. I'd check whether failed or partial listings can leave stale entries, whether attachment changes are reflected after shutdown and restart, and whether the block listing still handles multiple backends correctly. I'd also ask what needs AdminVM's `virt_mode` now that the PVH shortcut is omitted, and whether #855 can be closed or needs to land first.

6. I would have skimmed these sentences:

   > The PCI caching is one commit, "ext/pci: cache PCI devices and their attachments", based on Ben's "Cache libvirt device nodes" and "Cache PCI devices" from #855, with Ben as co-author.

   > Ben asked to omit his two block commits.

   > Ben accepts this.

   > Written with AI assistance: Ben Grande wrote the first version of the PCI caching in #855; Claude Opus 5.5 rebased and extended it and squashed it into one commit with him as co-author; Claude Fable 5.1 wrote the block commit and its tests (16 Dec); Claude Opus 5.5 wrote the other commits and the commit messages of this revision, and ran the tests and benchmarks; Claude Fable 5.1 drafted the changed parts of this text and Claude Opus 5.5 wrote the rest; GPT 6.3 Astra reviewed the plan, the patches and the commit series' shape, and edited this text; nothing was checked by hand.

7. Yes. I'd want to see how much time the caches actually save and whether the live tests cover attachment invalidation. Those results determine whether the extra state is worth maintaining.
