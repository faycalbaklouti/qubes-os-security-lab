1. This speeds up block and PCI device listings by avoiding repeated libvirt XML reads. It builds on Ben's PCI caching work, adds cache invalidation and shares one attachment scan across a block device listing. It also exposes dom0's virtualization mode through AdminVM.

2. Users listing many block devices on one backend see slow `qvm-block ls` output. PCI listings also repeat XML reads, though the text doesn't say how much delay that causes.

3. qubesd caches dom0's PCI inventory and node data, caches running qubes' PCI attachments until relevant events invalidate them, and scans block attachments once per listing. AdminVM gains a read-only `virt_mode` property.

4. Repeated XML reads account for the extra work. The PCI inventory can stay cached because the design assumes no PCI hotplug. Attachments can change, so they need separate invalidation. The configured virtualization mode can't reliably tell us how a qube is currently running.

5. I'd check whether changing assignments while a qube is halted produces the right list after startup, whether failed enumeration leaves the cache empty, and whether block listings still report every frontend correctly. I'd also ask why the four failing tests can't be fixed in the commit that breaks them and whether the AdminVM property needs to be part of this PR.

6. I would have skimmed or skipped:
   - “Ben's "Cache libvirt device nodes" and "Cache PCI devices" are rebased onto main.”
   - “Ben asked to omit his two block commits.”
   - “Ben accepts this.”
   - “Written with AI assistance: Ben Grande wrote his two commits; Claude Fable 5.1 wrote the block commits and their tests (16 Dec); Claude Opus 5.5 wrote the other commits of ours, rebased Ben's two commits, ran the tests and the benchmarks; Claude Opus 5.5 wrote this text; GPT 6.3 Astra reviewed the plan, the patches and the tree's shape, and cut this text; nothing was checked by hand.”

7. Yes. I'd want to see how much time the caches save at realistic device counts and whether the tests cover stale attachments across detach, shutdown and restart. The visible text explains the mechanism but doesn't quantify the benefit.
