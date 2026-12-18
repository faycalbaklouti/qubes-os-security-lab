# Council REV-1047-BEN-body, round 1 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.pre-council.md: openai/gpt-6.3-astra | 3 cuts applied, 0 not found | - | - | 34 s |
| reader body.pre-council.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |
| cut body-diff.txt: openai/gpt-6.3-astra | 3 cuts applied, 0 not found | - | - | 37 s |
| reader body-diff.txt: openai/gpt-6.3-astra | ok | 1 | not stated: 2 | 41 s |
| cut FACTS-body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 35 s |
| reader FACTS-body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 39 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.pre-council.md

Cut text: `/srv/lanes/council/REV-1047-BEN-body/round-1/cut-body.pre-council.md` (3 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "On each access it returns the mode that dom0's kernel reports in" WITH "Each read returns the mode dom0's kernel reports in"
- REPLACE "the nested dom0 hung before the disk unlock, so only the new unit test covers" WITH "nested dom0 hung before disk unlock, so only the new unit test covers"
- REPLACE "After a new boot, the block, PCI and USB listings printed the same output as the benchmarked commits, with times in the same range" WITH "After reboot, block, PCI and USB listings matched the benchmarked commits' output and timing range"

### Reader

1. This speeds up block and PCI device listings by avoiding repeated libvirt XML reads. It also gives AdminVM a read-only `virt_mode` property that reports dom0's running mode.

2. Users running `qvm-block ls` see slow listings when one backend has many devices. PCI listings also do redundant work, though the text doesn't say how much that costs users.

3. qubesd scans block attachments once per listing, caches dom0's PCI inventory and node XML for its lifetime, and caches each running qube's PCI attachments until attach, detach or shutdown. It drops the PVH check and reads dom0's mode from sysfs.

4. One scan avoids repeating the same work for every block device. The PCI inventory is assumed stable because PCI hotplug is unsupported. Attachments can change, so their cache has a shorter lifetime. The configured `virt_mode` can't reliably tell us how a qube is running. Why AdminVM needs the new property beyond Ben requesting it isn't stated.

5. I'd check that changing assignments while a qube is halted, restarting it, and detaching a device after unassigning it all produce correct listings. I'd also check how partial libvirt failures affect subsequent listings. Can the four failing tests be fixed in the commit that breaks them? Does this depend on #855 merging first?

6. I would have skimmed these sentences:

   > Ben's "Cache libvirt device nodes" and "Cache PCI devices" are rebased onto main.

   > Ben asked to omit his two block commits.

   > Ben accepts this.

   > Written with AI assistance: Ben Grande wrote his two commits; Claude Fable 5.1 wrote the block commits and their tests (16 Dec); Claude Opus 5.5 wrote the other commits of ours, rebased Ben's two commits, ran the tests and the benchmarks; Claude Opus 5.5 wrote this text; GPT 6.3 Astra reviewed the plan, the patches and the tree's shape, and cut this text; nothing was checked by hand.

7. Yes. I'd want to see how much time the caches save on a real system and whether the tests exercise stale attachments across shutdown and restart. The visible text gives me the mechanism but no performance results.

## body-diff.txt

Cut text: `/srv/lanes/council/REV-1047-BEN-body/round-1/cut-body-diff.txt` (3 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "On each access it returns the mode that dom0's kernel reports in" WITH "On each access it reads dom0's mode from"
- REPLACE "an empty string if that file can't be read" WITH "an empty string if the read fails"
- REPLACE "After a new boot, the block, PCI and USB listings printed the same output as the benchmarked commits, with times in the same range" WITH "After a reboot, block, PCI and USB listings matched the benchmarked commits' output, with times in the same range"

### Reader

1. The PR appears to cache device information to speed up device listings. This revision also gives AdminVM a read-only `virt_mode` that reports how dom0 actually booted.

2. Not stated. The previous draft would have reported `pv` even on a PVH dom0, but the diff doesn't say what breaks for users today.

3. AdminVM reads `/sys/hypervisor/guest_type` each time someone requests `virt_mode`. It returns `pv` or `pvh`, or an empty string if the read fails.

4. Reading the actual mode avoids assuming every dom0 runs in PV mode. Why read it on every access, and why return an empty string on failure? Not stated.

5. I'd check which device code needs `AdminVM.virt_mode`, whether its callers handle an empty string correctly, and whether reading sysfs on every access affects the performance gain. I'd also check that the 103 failures and 36 errors match the base branch.

6. I skimmed the updated test counts and these sentences:

   > After a reboot, block, PCI and USB listings matched the benchmarked commits' output, with times in the same range ([logs](PROOF_URL)).

   > Written with AI assistance: Ben Grande wrote his two commits; Claude Fable 5.1 wrote the block commits and their tests (16 Dec); Claude Opus 5.5 wrote the other commits of ours, rebased Ben's two commits, ran the tests and the benchmarks; Claude Opus 5.5 wrote this text; GPT 6.3 Astra reviewed the plan, the patches and the tree's shape, and cut this text; nothing was checked by hand.

7. Yes. I'd want to see the before-and-after timings and how the tests establish that cached device listings stay correct after devices or qubes change. I'd also want to see what the PVH unit test covers, since the live PVH boot failed.

## FACTS-body.md

Cut text: `/srv/lanes/council/REV-1047-BEN-body/round-1/cut-FACTS-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Its value is the mode the kernel of dom0 reports in `/sys/hypervisor/guest_type`, lowercased:" WITH "It reports the lowercase value of dom0's `/sys/hypervisor/guest_type`:"
- REPLACE "It is read on each access, with no cache." WITH "Each access rereads the file."
- REPLACE "libvirt can't give it: its Xen driver describes Domain-0 with a fixed OS type." WITH "libvirt's Xen driver reports a fixed OS type for Domain-0."
- REPLACE "If that file can't be read (not running on Xen, as in the unit-test container), the value is empty:" WITH "If the read fails (as in the unit-test container without Xen), the value is empty:"
- REPLACE "No live PVH result: booted with Xen's `dom0=pvh`, the nested lab's dom0 hangs while probing QEMU's virtio serial device, before the disk unlock (twice, also with the virtio devices behind the emulated IOMMU)." WITH "With `dom0=pvh`, dom0 hung twice probing QEMU's virtio serial device before disk unlock, even with the virtio devices behind the emulated IOMMU."
- REPLACE "PVH is covered by the unit test only, which mocks the file." WITH "Only the unit test covered PVH."

### Reader

1. This speeds up block and PCI device listings by cutting repeated libvirt XML reads. It also adds a read-only `virt_mode` property to AdminVM. The introductory notes describe a dynamic value, but the visible change list still says it is always `"pv"`.

2. Users listing many block devices on one backend see `qvm-block ls` slow down. PCI listings also repeat XML reads, though the text doesn't say how much delay users see.

3. qubesd caches dom0's PCI devices and node data, invalidates each qube's attachment cache on attach, detach and shutdown, and looks up block attachments once per listing. The introductory notes say AdminVM reads its virtualization mode from the kernel on each access.

4. The caches avoid repeated libvirt work while allowing attachment changes to take effect. Caching the PCI inventory assumes no PCI hotplug. The kernel supplies dom0's actual mode because libvirt reports a fixed OS type for Domain-0.

5. I'd check that attachment listings stay correct across shutdown, reassignment and restart, and that the benchmarks show a worthwhile improvement. I'd ask whether the four failing tests can be fixed in the commit that breaks them, whether #855 must land first, and which `virt_mode` description matches the code. I'd also check whether an empty value on read failure is the intended API behavior.

6. I would skip these sentences:

   - “The current description is in body.live.md (as posted).”
   - “Only two pieces change; everything else stays byte for byte.”
   - “Keep it as one list item, one or two short sentences, in the style of the other items of that list.”
   - “Keep it to two or three short sentences, plain, past tense for the runs.”
   - “Ben asked to omit his two block commits.”
   - “Ben accepts this.”
   - “Written with AI assistance: Ben Grande wrote his two commits; Claude Fable 5.1 wrote the block commits and their tests (16 Dec); Claude Opus 5.5 wrote the other commits of ours, rebased Ben's two commits, ran the tests and the benchmarks; Claude Opus 5.5 wrote this text; GPT 6.3 Astra reviewed the plan, the patches and the tree's shape, and cut this text; nothing was checked by hand.”

7. Yes. I'd want to see the measured speedup, whether the cached listings matched the original output, and which cache invalidation paths were exercised on live Qubes. I'd also want confirmation that PVH dom0 was covered only by a unit test.
