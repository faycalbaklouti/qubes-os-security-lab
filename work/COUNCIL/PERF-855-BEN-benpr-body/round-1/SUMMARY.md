# Council PERF-855-BEN-benpr-body, round 1 (prose, QubesOS/qubes-core-admin), author claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 19 cuts applied, 0 not found | - | - | 45 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/PERF-855-BEN-benpr-body/round-1/cut-body.md` (19 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Detaching a block device fails on your branch, and attaching it again is refused." WITH "Your branch refuses both detach and reattach of a block device."
- REPLACE "The `device-list-attached:block` cache is filled before the attach and never updated, so the detach says the device is not attached." WITH "The `device-list-attached:block` cache never updates after the initial lookup before attach, so detach reports no attachment."
- DELETE "Six existing block unit tests fail on your head through the blockStats probe."
- REPLACE "Listing dom0's attached PCI devices raises AttributeError, because the pvh check reads `virt_mode` and dom0 has none." WITH "Listing dom0's attached PCI devices raises AttributeError because the pvh check reads dom0's missing `virt_mode`."
- REPLACE "These caches can't be invalidated reliably on Xen: libvirt's libxl driver emits none of the device-added or device-removed events your TODO suggests." WITH "Xen lacks reliable cache invalidation: libvirt's libxl driver emits neither device-added nor device-removed events."
- DELETE "Six commits go on top of yours, as you asked."
- REPLACE "The first drops the block attachment caches and the blockStats probe. The second drops the PCI lifetime caches, their attach and detach handlers and the pvh check. The handlers and `find_unused_frontend` are back as on your base." WITH "This drops the block attachment caches and blockStats probe, restoring the original block handlers and `find_unused_frontend`. It also drops the PCI lifetime caches, their attach and detach handlers and the pvh check."
- REPLACE "Your node device XML memo per `PCIDevice` stays, holding only the XML string, so a listed PCI device reads its node XML once instead of twice." WITH "Each `PCIDevice` still stores only the node XML string, reading it once per listing instead of twice."
- REPLACE "The fourth commit is the replacement: the `device-list:block` handler builds the attachment map once per listing, with the `get_device_attachments()` pass the extension already has, and gives it to every device it lists." WITH "The `device-list:block` handler calls the existing `get_device_attachments()` once per listing and shares the resulting map across all listed devices."
- REPLACE "Each listing is one snapshot and nothing is kept between listings, so nothing needs invalidating. Nothing caches the domain XML." WITH "The snapshot lasts only for the listing, so it needs no invalidation. Domain XML isn't cached."
- DELETE "The other three commits are tests."
- REPLACE "The cost on main is the number of XMLDesc calls, not the call itself. One takes about 0.15 ms, and a six-device listing with 13 running qubes made 63 of them, because each device read running qube after running qube until it found its frontend." WITH "On main, each device scans running qubes until it finds its frontend. With 13 running qubes, listing six devices took 63 XMLDesc calls at about 0.15 ms each."
- REPLACE "With one pass per listing, that listing makes 13 XML reads and qubesd load makes 26 instead of 312." WITH "One pass cuts the listing to 13 XML reads and qubesd load from 312 to 26."
- REPLACE "The one limitation: a device looked up on its own, outside a listing, still reads the XML of every running qube on each access." WITH "Outside a listing, each device lookup still reads every running qube's XML."
- REPLACE "I didn't measure again on this branch. The code these commits add is the same here, only the base is older." WITH "I didn't remeasure on this branch. The added code is identical, but the base is older."
- REPLACE "the installed package's libvirt templates and extension entry points are the same as on your base" WITH "the installed libvirt templates and extension entry points match your base"
- REPLACE "your base passes, your head fails the detach and the reattach, this PR passes." WITH "your base and this PR pass; your head fails both detach and reattach."
- REPLACE "the six block tests above fail on your head and pass here, and nothing fails only here." WITH "the blockStats probe accounts for all six failures fixed here. No new failures."
- REPLACE "I had no PCI device attached to a qube on this host, so the PCI listing of a running qube's attached devices is not covered." WITH "No qube on this host had a PCI device attached, so listing a running qube's PCI attachments remains untested."

### Reader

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
