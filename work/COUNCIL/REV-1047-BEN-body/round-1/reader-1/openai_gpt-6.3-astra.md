1. This speeds up block and PCI device listings by avoiding repeated libvirt XML reads. It also gives AdminVM a read-only `virt_mode` property that reports dom0's running mode.

2. Users running `qvm-block ls` see slow listings when one backend has many devices. PCI listings also do redundant work, though the text doesn't say how much that costs users.

3. qubesd scans block attachments once per listing, caches dom0's PCI inventory and node XML for its lifetime, and caches each running qube's PCI attachments until attach, detach or shutdown. It drops the PVH check and reads dom0's mode from sysfs.

4. One scan avoids repeating the same work for every block device. The PCI inventory is assumed stable because PCI hotplug is unsupported. Attachments can change, so their cache has a shorter lifetime. The configured `virt_mode` can't reliably tell us how a qube is running. Why AdminVM needs the new property beyond Ben requesting it isn't stated.

5. I'd check that changing assignments while a qube is halted, restarting it, and detaching a device after unassigning it all produce correct listings. I'd also check how partial libvirt failures affect subsequent listings. Can the four failing tests be fixed in the commit that breaks them? Does this depend on #855 merging first?

6. I would have skimmed these sentences:

   > Ben's "Cache libvirt device nodes" and "Cache PCI devices" are rebased onto main.

   > Ben asked to omit his two block commits.

   > Ben accepts this.

   > Written with AI assistance: Ben Grande wrote his two commits; Claude Fable 5.1 wrote the block commits and their tests (16 Dec); Claude Opus 5.5 wrote the other commits of ours, rebased Ben's two commits, ran the tests and the benchmarks; Claude Opus 5.5 wrote this text; GPT 6.3 Astra reviewed the plan, the patches and the tree's shape, and cut this text; nothing was checked by hand.

7. Yes. I'd want to see how much time the caches save on a real system and whether the tests exercise stale attachments across shutdown and restart. The visible text gives me the mechanism but no performance results.
