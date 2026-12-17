# Council PERF-855-BEN-qubespr-body, round 2 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.r2.md: openai/gpt-6.3-astra | 15 cuts applied, 0 not found | - | - | 50 s |
| reader body.r2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 52 s |
| cut cut-title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 26 s |
| reader cut-title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 62 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.r2.md

Cut text: `/srv/lanes/council/PERF-855-BEN-qubespr-body/round-2/cut-body.r2.md` (15 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "For each device, qubesd scans the libvirt XML of the running qubes until it finds the frontend." WITH "For each device, qubesd scans running qubes' libvirt XML until it finds the frontend."
- REPLACE "Each PCI listing of dom0 reads each device's node XML twice. Listing the attached devices reads each running qube's domain XML on every call." WITH "Every dom0 PCI listing reads each device's node XML twice. Every attachment listing reads each running qube's domain XML."
- REPLACE "are rebased onto main here." WITH "are rebased onto main."
- REPLACE "The commits on top of his:" WITH "Our changes:"
- REPLACE "A qube's attached list is dropped on device-attach, device-detach and domain-shutdown, so the next listing reads libvirt again." WITH "device-attach, device-detach and domain-shutdown drop the qube's attachment cache. The next listing rereads libvirt."
- REPLACE "Only complete lists are cached, and both caches are cleared on qubes-close." WITH "qubesd caches only complete lists and clears both caches on qubes-close."
- REPLACE "The PVH check is dropped because `virt_mode` reports the configured mode, not the running mode." WITH "Drop the PVH check: `virt_mode` reports the configured mode, not the running mode."
- REPLACE "A cached device keeps its node XML string instead of the libvirt node object." WITH "Cached devices keep the node XML string, not the libvirt node object."
- REPLACE "All block devices share one `get_device_attachments()` pass per listing. Nothing is cached between listings." WITH "Block devices share one `get_device_attachments()` pass per listing, with no cache between listings."
- REPLACE "Ben's two block commits are left out, as he asked." WITH "Ben asked to omit his two block commits."
- REPLACE "As in other device extensions, changes outside qubesd (virsh, xl) don't invalidate the PCI caches. Ben accepts this limitation." WITH "As in other device extensions, changes outside qubesd (virsh, xl) don't invalidate the PCI caches. Ben accepts this."
- REPLACE "Listing times are medians (min-max) of 40 runs per arm." WITH "Listing times show medians (min-max) over 40 runs per arm."
- REPLACE "On hardware the times can differ, but the call counts don't." WITH "Hardware can affect timings, not call counts."
- REPLACE "Block, PCI and USB listings match main, as does the output of attaching, detaching and reattaching a block device." WITH "Block, PCI and USB listings and block attach, detach and reattach output match main."
- REPLACE "The same six existing `TC_00_Devices_PCI` tests fail on both main and this PR." WITH "The same six existing `TC_00_Devices_PCI` tests fail on main and this PR."

### Reader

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

## cut-title.txt

Cut text: `/srv/lanes/council/PERF-855-BEN-qubespr-body/round-2/cut-cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is a performance improvement for listing PCI and block devices. The title doesn't say where the time goes or how much faster listing becomes.

2. Not stated.

3. It aims to speed up PCI and block device listings. The implementation is not stated.

4. Not stated.

5. Where is the bottleneck? How much time does the change save on a typical system? Do both listings still return the same devices, attributes and attachment information?

6. None. Only the title was visible.

7. Yes. I'd want to see before-and-after timings and confirmation that the listings are unchanged. No “Testing and verification” section was visible.
