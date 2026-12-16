1. This fixes block and PCI device handling on the proposed branch while keeping the performance benefits of doing less work per listing. It replaces caches that can go stale with data shared only for the duration of a listing.

2. On your branch, users who attach a block device can’t detach it because the cache still says it’s unattached. Reattaching can fail because the frontend map still shows the old attachment. Listing dom0’s attached PCI devices raises `AttributeError` because dom0 has no `virt_mode`.

3. It restores the original block attachment handlers and `find_unused_frontend`, removes the `blockStats` probe, and drops the PCI caches, their update handlers and the PVH check. Block devices share one attachment map per listing. Each PCI device reads its node XML once instead of twice.

4. The libxl driver doesn’t emit the events needed to keep the caches current. Sharing one map per listing avoids repeated scans without carrying stale state into the next listing. In the example, that cuts 63 domain XML reads to 13.

5. I’d check that removing the PVH check preserves the intended behavior for PVH guests, that detach and reattach work across different frontends, and that the integration tests cover dom0 PCI listing. What does “qubesd load from 312 to 26” measure, and over what interval?

6. I skimmed these sentences:
   - “Domain XML isn't cached.”
   - “Written with AI assistance: Claude Fable 5.1 wrote the six commits, ran the measurements and wrote this text; Claude Opus 5.5 put the commits on this branch, adapted the tests and two commit messages, and ran the tests here; GPT 6.3 Astra reviewed the plan, the patch, both trees and this text; nothing was checked by hand.”

7. Yes. I’d want to see which failures the integration tests reproduced on the proposed branch and whether the performance measurements on main also hold on the branch I’d merge.
