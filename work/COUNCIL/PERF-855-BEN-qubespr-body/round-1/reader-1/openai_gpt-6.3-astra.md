1. This PR speeds up block and PCI device listings by reducing repeated libvirt queries. It rebases Ben's PCI caching work from #855 and changes block listings to look up all attachments in one pass.

2. Users running `qvm-block ls` with many devices on one backend wait while the same running qubes are scanned repeatedly. PCI listings also repeat XML reads, though the text doesn't say how much delay users see.

3. qubesd caches dom0's PCI inventory and node XML for its lifetime. It caches each running qube's PCI attachments until an attach, detach or shutdown event. Block listings share one attachment lookup per invocation. AdminVM also gets a read-only `virt_mode` of `"pv"`.

4. The PCI cache avoids repeated reads while allowing qubesd to refresh attachments after changes it knows about. The block lookup avoids repeated scans without keeping state between listings. The text explains why the configured virtualization mode is unreliable, but not why AdminVM needs a `virt_mode` property.

5. I'd check whether a PCI device added or removed while qubesd is running can leave the inventory stale, and whether failed or partial attachment changes invalidate the right cache. I'd also check that block listings still report the correct frontend for every device. Before merging, I'd want Ben's signatures and the four failing tests addressed at the commit that breaks them.

6. I skimmed or would have skipped:

   - “Ben's two block commits are left out, as he asked.”
   - “Builds on QubesOS/qubes-core-admin#855.”
   - “Written with AI assistance: Ben Grande wrote his two commits; Claude Fable 5.1 wrote the block commits and their tests (16 Dec); Claude Opus 5.5 wrote the other commits of ours, rebased Ben's two commits, ran the tests and the benchmarks; Claude Opus 5.5 wrote this text; GPT 6.3 Astra reviewed the plan, the patches and the tree's shape, and cut this text; nothing was checked by hand.”

7. Yes. I'd want to see the measured improvement for block and PCI listings separately, the device and qube counts, and whether the tests exercised cache invalidation after changing assignments while a qube was halted.
