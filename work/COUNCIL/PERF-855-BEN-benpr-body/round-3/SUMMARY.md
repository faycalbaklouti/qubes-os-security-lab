# Council PERF-855-BEN-benpr-body, round 3 (prose, QubesOS/qubes-core-admin), author claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r3.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 50 s |
| reader body-r3.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 39 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r3.md

Cut text: `/srv/lanes/council/PERF-855-BEN-benpr-body/round-3/cut-body-r3.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The `device-list-attached:block` cache stays as it was before attach, so detach reports no attachment." WITH "The `device-list-attached:block` cache misses the new attachment, so detach reports none."
- REPLACE "Listing dom0's attached PCI devices raises AttributeError because the pvh check reads dom0's missing `virt_mode`." WITH "Listing dom0's PCI attachments raises AttributeError: the pvh check reads `virt_mode`, which dom0 lacks."
- REPLACE "The PCI lifetime caches, their attach and detach handlers and the pvh check go too." WITH "This also drops the PCI lifetime caches, their attach/detach handlers and the pvh check."
- REPLACE "Each `PCIDevice` now stores only the node XML string, reading it once per listing instead of twice." WITH "Each `PCIDevice` stores only its node XML string and reads it once per listing instead of twice."
- REPLACE "Nothing persists between listings, so the map needs no invalidation." WITH "The map lasts one listing, so it needs no invalidation."
- REPLACE "Outside a listing, each device lookup still reads every running qube's XML." WITH "Individual lookups still read every running qube's XML."
- REPLACE "I didn't remeasure here: the added code is identical, but the base is older." WITH "I didn't retime this older base; the added code is identical."
- REPLACE "The two new unit tests fail on your base, on your head and with the two fix commits reverted." WITH "Both new unit tests fail on your base, your head and with both fixes reverted."
- REPLACE "No qube here had a PCI device attached, so I couldn't test listing a running qube's PCI attachments." WITH "I couldn't test listing a running qube's PCI attachments: no qube here had one."

### Reader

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
