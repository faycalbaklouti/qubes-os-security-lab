1. This builds on Ben's #855 to speed up block and PCI device listings by reducing repeated libvirt calls. Block listings collect attachments once per request, while PCI listings reuse cached device and attachment data across requests.

2. Users running `qvm-block ls` with many devices on one backend wait while qubesd repeatedly scans running qubes' XML. PCI listings also reread device and domain XML unnecessarily.

3. It rebases Ben's two PCI caching commits, adds attachment cache invalidation and cleanup, and collects block attachments in one pass per listing. It also drops the PVH check and gives AdminVM a read-only `virt_mode` of `"pv"`.

4. A single pass removes repeated block scans without keeping state between requests. The PCI caches avoid repeated XML reads, and attachment events and shutdown tell qubesd when to refresh them. Why the dom0 PCI inventory can safely be cached for qubesd's lifetime isn't stated.

5. I'd check what happens when a PCI device appears or disappears while qubesd is running, whether failed attachment queries leave the cache empty, and whether changing assignments while halted produces the right listing after startup. I'd also want Ben's signatures and the four failing tests addressed so each commit passes on its own.

6. I would have skimmed or skipped these sentences:
   - “Ben asked to omit his two block commits.”
   - “Ben accepts this.”
   - “Builds on QubesOS/qubes-core-admin#855.”
   - “Written with AI assistance: Ben Grande wrote his two commits; Claude Fable 5.1 wrote the block commits and their tests (16 Dec); Claude Opus 5.5 wrote the other commits of ours, rebased Ben's two commits, ran the tests and the benchmarks; Claude Opus 5.5 wrote this text; GPT 6.3 Astra reviewed the plan, the patches and the tree's shape, and cut this text; nothing was checked by hand.”

7. Yes. I'd want to see how much faster each listing gets on real hardware, at what device counts, and whether the tests exercise cache invalidation as well as repeated reads.
