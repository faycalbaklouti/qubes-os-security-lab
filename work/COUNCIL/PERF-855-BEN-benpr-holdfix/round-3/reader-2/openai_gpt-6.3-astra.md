1. The device attachment caches on the proposed branch break block detach and reattach. The change replaces them with a map built once per listing, retaining the benefit of fewer XML reads without keeping stale attachment state. It also fixes PCI listing in dom0.

2. On the proposed branch, users can't detach a newly attached block device or reattach a previously detached one. Listing dom0's PCI attachments raises `AttributeError`. On main, the problem is repeated scans of running qubes for each device.

3. It restores the original block handlers, removes the persistent attachment caches and PCI PVH check, and builds a fresh block attachment map for each listing. Each PCI device reads its node XML once per listing.

4. The libvirt Xen driver doesn't emit the events needed to invalidate the caches reliably. A map that lasts only for one listing avoids that problem while reducing repeated XML reads.

5. I'd check that removing the PVH check preserves the intended PCI behavior for actual PVH guests. I'd also check whether the integration tests exercise detach and reattach on the proposed branch, and how the listing timings compare with main at different qube and device counts.

6. I skimmed these sentences:
   - “It also drops the PCI lifetime caches, their attach/detach handlers and the PVH check.”
   - “Domain XML isn't cached.”
   - “Written with AI assistance: Claude Fable 5.1 wrote the six commits, ran the measurements and wrote this text; Claude Opus 5.5 put the commits on this branch, adapted the tests and three commit messages, ran the tests here and edited this text; GPT 6.3 Astra reviewed the plan, the patch and both trees, and reviewed and cut this text; nothing was checked by hand.”

7. Yes. I'd want to know which branch each test ran against, why qubesd was stopped for the integration test, and how much of the performance improvement survives without persistent caching.
