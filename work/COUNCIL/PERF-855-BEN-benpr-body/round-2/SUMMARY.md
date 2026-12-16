# Council PERF-855-BEN-benpr-body, round 2 (prose, QubesOS/qubes-core-admin), author claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r2.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 39 s |
| reader body-r2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 49 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r2.md

Cut text: `/srv/lanes/council/PERF-855-BEN-benpr-body/round-2/cut-body-r2.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Your branch refuses both detach and reattach of a block device." WITH "Block detach and reattach fail on your branch."
- REPLACE "The `device-list-attached:block` cache never updates after the initial lookup before attach, so detach reports no attachment." WITH "The `device-list-attached:block` cache stays as it was before attach, so detach reports no attachment."
- REPLACE "The attachment map keeps the old frontend, so the reattach says it already is." WITH "The map keeps the old frontend, so reattach reports an existing attachment."
- REPLACE "This drops the block attachment caches and blockStats probe, restoring the original block handlers and `find_unused_frontend`." WITH "Dropping the block attachment caches and blockStats probe restores the original handlers and `find_unused_frontend`."
- REPLACE "It also drops the PCI lifetime caches, their attach and detach handlers and the pvh check." WITH "The PCI lifetime caches, their attach and detach handlers and the pvh check go too."
- REPLACE "The `device-list:block` handler calls the existing `get_device_attachments()` once per listing and shares the resulting map across all listed devices. The snapshot lasts only for the listing, so it needs no invalidation." WITH "The `device-list:block` handler shares one `get_device_attachments()` map per listing. Nothing persists between listings, so the map needs no invalidation."
- REPLACE "On main, each device scans running qubes until it finds its frontend. With 13 running qubes, listing six devices took 63 XMLDesc calls at about 0.15 ms each." WITH "On main, each device scans running qubes for its frontend. Listing six devices with 13 running qubes took 63 XMLDesc calls at about 0.15 ms each."
- REPLACE "I didn't remeasure on this branch. The added code is identical, but the base is older." WITH "I didn't remeasure here: the added code is identical, but the base is older."
- REPLACE "I ran the integration test `qubes.tests.integ.devices_block` TC_10_Attach test_000_attach_reattach, with the new assertions, on a bare-metal Qubes OS 4.3.53 dom0 with qubesd stopped and the branch's code on PYTHONPATH (the installed libvirt templates and extension entry points match your base): your base and this PR pass; your head fails both detach and reattach." WITH "I ran `test_000_attach_reattach` with the new assertions on a bare-metal Qubes OS 4.3.53 dom0, with qubesd stopped and the branch's code on PYTHONPATH. The installed libvirt templates and extension entry points match your base. Your base and this PR pass; your head fails both detach and reattach."
- REPLACE "In the CI container, `python3 -m qubes.tests.run` goes from 25 failures on your head to 19 here; the blockStats probe accounts for all six failures fixed here. No new failures." WITH "In the CI container, `python3 -m qubes.tests.run` drops from 25 failures on your head to 19 here. All six were due to the blockStats probe. No new failures."
- REPLACE "No qube on this host had a PCI device attached, so listing a running qube's PCI attachments remains untested." WITH "No qube here had a PCI device attached, so I couldn't test listing a running qube's PCI attachments."

### Reader

1. This fixes block and PCI device handling on the proposed branch while keeping the performance benefits of doing less work per listing. It replaces caches that can go stale with data shared only for the duration of a listing.

2. On your branch, users who attach a block device can’t detach it because the cache still says it’s unattached. Reattaching can fail because the frontend map still shows the old attachment. Listing dom0’s attached PCI devices raises `AttributeError` because dom0 has no `virt_mode`.

3. It restores the original block attachment handlers and `find_unused_frontend`, removes the `blockStats` probe, and drops the PCI caches, their update handlers and the PVH check. Block devices share one attachment map per listing. Each PCI device reads its node XML once instead of twice.

4. The libxl driver doesn’t emit the events needed to keep the caches current. Sharing one map per listing avoids repeated scans without carrying stale state into the next listing. In the example, that cuts 63 domain XML reads to 13.

5. I’d check that removing the PVH check preserves the intended behavior for PVH guests, that detach and reattach work across different frontends, and that the integration tests cover dom0 PCI listing. What does “qubesd load from 312 to 26” measure, and over what interval?

6. I skimmed these sentences:
   - “Domain XML isn't cached.”
   - “Written with AI assistance: Claude Fable 5.1 wrote the six commits, ran the measurements and wrote this text; Claude Opus 5.5 put the commits on this branch, adapted the tests and two commit messages, and ran the tests here; GPT 6.3 Astra reviewed the plan, the patch, both trees and this text; nothing was checked by hand.”

7. Yes. I’d want to see which failures the integration tests reproduced on the proposed branch and whether the performance measurements on main also hold on the branch I’d merge.
