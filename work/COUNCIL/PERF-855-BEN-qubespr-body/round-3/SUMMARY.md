# Council PERF-855-BEN-qubespr-body, round 3 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.r3.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 54 s |
| reader body.r3.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 52 s |
| cut cut-title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 32 s |
| reader cut-title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 52 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.r3.md

Cut text: `/srv/lanes/council/PERF-855-BEN-qubespr-body/round-3/cut-body.r3.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The attached-device listing of each qube reads its domain XML on every call." WITH "Each listing of attached devices rereads the qube's domain XML."
- REPLACE "PCI hotplug is unsupported, as his commit assumes, so dom0's list isn't refreshed while qubesd runs." WITH "Ben's commit assumes PCI hotplug is unsupported."
- REPLACE "The next listing rereads libvirt. This also covers an assignment changed while the qube was halted" WITH "The next listing rereads libvirt, picking up assignments changed while the qube was halted"
- REPLACE "Block devices share one `get_device_attachments()` pass per listing, with no cache between listings." WITH "Block devices share one `get_device_attachments()` pass, discarded after each listing."
- REPLACE "Ben's two commits got new ids in the rebase and have no signature, so they need yours, Ben." WITH "Ben, your two rebased commits have new IDs and need your signature."
- REPLACE "Listing times show medians (min-max) over 40 runs per arm." WITH "Listing times are medians (min-max) of 40 runs per arm."
- REPLACE "The same six existing `TC_00_Devices_PCI` tests fail on main and this PR." WITH "The same six existing `TC_00_Devices_PCI` tests fail on both."
- REPLACE "The six failures on main and here are all at `assertDeviceIs`, `qubes/tests/integ/devices_pci.py:84`." WITH "All six failures on both branches are at `assertDeviceIs`, `qubes/tests/integ/devices_pci.py:84`."

### Reader

1. This speeds up block and PCI device listings by avoiding repeated libvirt XML reads. It builds on Ben's PCI caching work in #855 and adds a separate optimization for block devices.

2. Users with many block devices on one backend see slow `qvm-block ls` output because qubesd repeatedly scans running qubes for attachments. PCI listings also read each device's node XML twice and reread domain XML on every attachment listing.

3. qubesd caches dom0's PCI inventory and node data for its lifetime. It caches each running qube's PCI attachments until attach, detach or shutdown. Block devices share one attachment scan per listing. AdminVM also gains a read-only `virt_mode` of `"pv"`.

4. The PCI inventory is assumed stable because PCI hotplug is unsupported. Invalidating attachment caches on shutdown picks up assignments changed while a qube was halted. The block optimization avoids repeated scans without keeping state between listings. The PVH check goes because configured and running modes can differ.

5. I'd check whether the four failing tests can be fixed in the commit that introduces the failures, and get Ben's signatures on the rebased commits. I'd also check that failed or partial libvirt queries can't leave stale attachments cached, that changing assignments while halted works, and whether the AdminVM property belongs in this PR.

6. I would have skimmed these sentences:
   - “Ben asked to omit his two block commits.”
   - “Ben accepts this.”
   - “Written with AI assistance: Ben Grande wrote his two commits; Claude Fable 5.1 wrote the block commits and their tests (16 Dec); Claude Opus 5.5 wrote the other commits of ours, rebased Ben's two commits, ran the tests and the benchmarks; Claude Opus 5.5 wrote this text; GPT 6.3 Astra reviewed the plan, the patches and the tree's shape, and cut this text; nothing was checked by hand.”

7. Yes. I'd want to see how much faster listings get with realistic device counts and whether the tests cover cache invalidation across detach, shutdown and restart. The visible text explains the optimization but gives no indication of the size of the improvement.

## cut-title.txt

Cut text: `/srv/lanes/council/PERF-855-BEN-qubespr-body/round-3/cut-cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is a performance improvement for listing PCI and block devices. The title marks it as low priority.

2. Listing PCI and block devices is slower than desired. Who is affected and how much time they lose are not stated.

3. It aims to speed up both listings. The implementation is not stated.

4. Not stated.

5. Where does the time go today? How much faster are both listings on a real system, and do they still return the same devices and metadata?

6. None. Only the title was visible.

7. Yes. I'd look for before-and-after timings and a check that the listings still match. No “Testing and verification” section was visible.
