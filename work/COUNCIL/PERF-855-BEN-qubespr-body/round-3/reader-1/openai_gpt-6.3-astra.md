1. This speeds up block and PCI device listings by avoiding repeated libvirt XML reads. It builds on Ben's PCI caching work in #855 and adds a separate optimization for block devices.

2. Users with many block devices on one backend see slow `qvm-block ls` output because qubesd repeatedly scans running qubes for attachments. PCI listings also read each device's node XML twice and reread domain XML on every attachment listing.

3. qubesd caches dom0's PCI inventory and node data for its lifetime. It caches each running qube's PCI attachments until attach, detach or shutdown. Block devices share one attachment scan per listing. AdminVM also gains a read-only `virt_mode` of `"pv"`.

4. The PCI inventory is assumed stable because PCI hotplug is unsupported. Invalidating attachment caches on shutdown picks up assignments changed while a qube was halted. The block optimization avoids repeated scans without keeping state between listings. The PVH check goes because configured and running modes can differ.

5. I'd check whether the four failing tests can be fixed in the commit that introduces the failures, and get Ben's signatures on the rebased commits. I'd also check that failed or partial libvirt queries can't leave stale attachments cached, that changing assignments while halted works, and whether the AdminVM property belongs in this PR.

6. I would have skimmed these sentences:
   - “Ben asked to omit his two block commits.”
   - “Ben accepts this.”
   - “Written with AI assistance: Ben Grande wrote his two commits; Claude Fable 5.1 wrote the block commits and their tests (16 Dec); Claude Opus 5.5 wrote the other commits of ours, rebased Ben's two commits, ran the tests and the benchmarks; Claude Opus 5.5 wrote this text; GPT 6.3 Astra reviewed the plan, the patches and the tree's shape, and cut this text; nothing was checked by hand.”

7. Yes. I'd want to see how much faster listings get with realistic device counts and whether the tests cover cache invalidation across detach, shutdown and restart. The visible text explains the optimization but gives no indication of the size of the improvement.
