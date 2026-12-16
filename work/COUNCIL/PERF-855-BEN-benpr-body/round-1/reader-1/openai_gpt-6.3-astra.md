1. This fixes regressions in the device caching changes on your branch while retaining most of the performance benefit. It collects block device attachments once per listing and avoids reading PCI device XML twice.

2. On your branch, users who attach a block device can't detach it or reattach it because the caches disagree about whether it's attached. Anyone listing dom0's attached PCI devices gets an `AttributeError`. On main, listing block devices repeatedly scans running qubes, putting unnecessary load on qubesd.

3. It removes the persistent block and PCI caches, restores the original block handlers, and removes the PCI `pvh` check. Block devices share one attachment map per listing, and each PCI device reads its node XML once per listing.

4. The libxl driver doesn't emit the device events needed to keep persistent caches current. A snapshot scoped to one listing avoids that problem while cutting the example from 63 domain XML reads to 13.

5. I'd check that attach, detach and reattach work in sequence, that dom0's PCI listing works, and that removing the `pvh` check preserves the intended behavior for PVH guests. What does “qubesd load from 312 to 26” measure, and over what interval? How does the full scan outside a listing affect individual lookups compared with main?

6. I would have skimmed these sentences:

   “It also drops the PCI lifetime caches, their attach and detach handlers and the pvh check.”

   “Domain XML isn't cached.”

   “Written with AI assistance: Claude Fable 5.1 wrote the six commits, ran the measurements and wrote this text; Claude Opus 5.5 put the commits on this branch, adapted the tests and two commit messages, and ran the tests here; GPT 6.3 Astra reviewed the plan, the patch, both trees and this text; nothing was checked by hand.”

7. Yes. I'd want to see which regressions the integration tests reproduced on your branch and which passed with this change. I'd also want to understand the load measurement and why the timing comparison uses main rather than your branch.
