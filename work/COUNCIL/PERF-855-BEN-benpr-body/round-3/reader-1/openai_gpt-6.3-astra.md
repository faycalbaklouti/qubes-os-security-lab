1. This fixes stale block device attachment information and a crash when listing dom0's PCI devices on the target branch. It keeps the performance benefit of scanning running qubes once per block device listing without retaining attachment information between requests.

2. On the target branch, users can’t detach a newly attached block device because the cache misses it, or reattach a detached device because the map still records its old frontend. Listing dom0's PCI attachments raises `AttributeError` because dom0 has no `virt_mode`. On main, listing block devices repeatedly scans running qubes.

3. It removes the persistent block and PCI caches, restores the original block attachment handlers and frontend selection, and removes the PCI `pvh` check. Block device listings share one attachment map per request. Each PCI device reads its node XML once per listing.

4. The libxl driver doesn’t emit the events needed to keep persistent attachment caches current. Limiting the map to one listing avoids that problem while eliminating repeated XML reads within the listing.

5. I’d check whether removing the `pvh` check changes which PCI attachments are reported for ordinary PVH qubes. I’d also ask what the qubesd load figures measure, which branch the integration tests ran against, and whether the timing results on main carry over to the target branch.

6. I’d skim these sentences:

   > Dropping the block attachment caches and blockStats probe restores the original handlers and `find_unused_frontend`.

   > Domain XML isn't cached.

   > Written with AI assistance: Claude Fable 5.1 wrote the six commits, ran the measurements and wrote this text; Claude Opus 5.5 put the commits on this branch, adapted the tests and two commit messages, ran the tests here and edited this text; GPT 6.3 Astra reviewed the plan, the patch, both trees and this text; nothing was checked by hand.

7. Yes. I’d want to see the detach and reattach sequence pass on the proposed branch, confirm that listing dom0’s PCI attachments works, and understand how the load reduction was measured.
