1. This speeds up block and PCI device listings by cutting repeated libvirt XML reads. It also adds a read-only `virt_mode` property to AdminVM. The introductory notes describe a dynamic value, but the visible change list still says it is always `"pv"`.

2. Users listing many block devices on one backend see `qvm-block ls` slow down. PCI listings also repeat XML reads, though the text doesn't say how much delay users see.

3. qubesd caches dom0's PCI devices and node data, invalidates each qube's attachment cache on attach, detach and shutdown, and looks up block attachments once per listing. The introductory notes say AdminVM reads its virtualization mode from the kernel on each access.

4. The caches avoid repeated libvirt work while allowing attachment changes to take effect. Caching the PCI inventory assumes no PCI hotplug. The kernel supplies dom0's actual mode because libvirt reports a fixed OS type for Domain-0.

5. I'd check that attachment listings stay correct across shutdown, reassignment and restart, and that the benchmarks show a worthwhile improvement. I'd ask whether the four failing tests can be fixed in the commit that breaks them, whether #855 must land first, and which `virt_mode` description matches the code. I'd also check whether an empty value on read failure is the intended API behavior.

6. I would skip these sentences:

   - “The current description is in body.live.md (as posted).”
   - “Only two pieces change; everything else stays byte for byte.”
   - “Keep it as one list item, one or two short sentences, in the style of the other items of that list.”
   - “Keep it to two or three short sentences, plain, past tense for the runs.”
   - “Ben asked to omit his two block commits.”
   - “Ben accepts this.”
   - “Written with AI assistance: Ben Grande wrote his two commits; Claude Fable 5.1 wrote the block commits and their tests (16 Dec); Claude Opus 5.5 wrote the other commits of ours, rebased Ben's two commits, ran the tests and the benchmarks; Claude Opus 5.5 wrote this text; GPT 6.3 Astra reviewed the plan, the patches and the tree's shape, and cut this text; nothing was checked by hand.”

7. Yes. I'd want to see the measured speedup, whether the cached listings matched the original output, and which cache invalidation paths were exercised on live Qubes. I'd also want confirmation that PVH dom0 was covered only by a unit test.
