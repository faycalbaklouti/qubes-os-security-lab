# Council PERF-855-BEN-benpr-holdfix, round 3 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 25 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 26 s |
| cut body.final.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 36 s |
| reader body.final.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## title.txt

Cut text: `/srv/lanes/council/PERF-855-BEN-benpr-holdfix/round-3/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- DELETE "the "

### Reader

1. This is a performance change to device listings. It replaces device caches with a single lookup each time devices are listed.

2. Not stated.

3. It removes the device caches and performs one lookup per listing.

4. Not stated.

5. What does the lookup retrieve, and how often is it currently performed? I'd check whether repeated listings get faster or slower and whether they return the same devices.

6. None.

7. Yes. I'd want to see before-and-after timings, especially for repeated listings where caching might help. The title alone doesn't establish a performance benefit.

## body.final.md

Cut text: `/srv/lanes/council/PERF-855-BEN-benpr-holdfix/round-3/cut-body.final.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Listing dom0's PCI attachments raises `AttributeError`: the PVH check reads `virt_mode`, which dom0 lacks." WITH "Listing dom0's PCI attachments raises `AttributeError` because the PVH check reads dom0's missing `virt_mode`."
- REPLACE "This also drops the PCI lifetime caches, their attach/detach handlers and the PVH check." WITH "It also drops the PCI lifetime caches, their attach/detach handlers and the PVH check."
- REPLACE "The block listing builds one `get_device_attachments()` map and drops it when the listing ends, so it needs no invalidation." WITH "Each block listing builds one `get_device_attachments()` map and discards it afterward, so it needs no invalidation."
- REPLACE "With one pass, a listing reads each running qube's XML once." WITH "A single pass reads each running qube's XML once per listing."
- REPLACE "Method, raw numbers and scripts are on the [benchmark page]" WITH "[Benchmark page] (method, raw numbers and scripts)"
- REPLACE "All six were due to the blockStats probe. No new failures." WITH "The `blockStats` probe caused all six. No new failures."
- REPLACE "Black is clean on the touched files and pylint gives 10.00/10 on the two modules." WITH "Black passes on the changed files; pylint scores both modules 10.00/10."

### Reader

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
