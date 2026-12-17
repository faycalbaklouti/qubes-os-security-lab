# Council PERF-855-BEN-qubespr-body, round 1 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.pre-council.md: openai/gpt-6.3-astra | 14 cuts applied, 0 not found | - | - | 67 s |
| reader body.pre-council.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 51 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 36 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 51 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.pre-council.md

Cut text: `/srv/lanes/council/PERF-855-BEN-qubespr-body/round-1/cut-body.pre-council.md` (14 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "On main, `qvm-block ls` gets slow when a backend has many devices. For each listed device, the block extension reads the libvirt XML of the running qubes one after another until it finds the frontend." WITH "On main, `qvm-block ls` slows down with many devices on one backend. For each device, it scans running qubes' libvirt XML until it finds the frontend."
- DELETE "With 50 block devices in sys-usb and 8 running qubes, one listing of sys-usb makes 447 domain XMLDesc calls."
- REPLACE "PCI listings also redo work on every call. A listing of dom0 reads each device's node XML twice, and the attached-device listing reads the domain XML of each running qube." WITH "Each PCI listing of dom0 reads each device's node XML twice. Each attached-device listing reads every running qube's domain XML."
- REPLACE "With them, qubesd keeps dom0's PCI device list and its node data for as long as it runs. It also keeps each running qube's list of attached PCI devices." WITH "qubesd caches dom0's PCI device list and node data for its lifetime, plus each running qube's attached PCI devices."
- REPLACE "The commits on top of his do the following:" WITH "The commits on top of his:"
- REPLACE "The PVH check is dropped, because virt_mode is the configured mode and not the one the qube runs in." WITH "The PVH check is dropped because `virt_mode` reports the configured mode, not the running mode."
- REPLACE "A block listing makes one `get_device_attachments()` pass, and all listed devices share it. Nothing is kept between listings." WITH "All block devices share one `get_device_attachments()` pass per listing. Nothing is cached between listings."
- REPLACE "Two things need a decision before merge:" WITH "Before merging:"
- REPLACE "Changes made outside qubesd (virsh, xl) don't invalidate the PCI caches. The other device extensions work the same way, and Ben is fine with that." WITH "As in other device extensions, changes outside qubesd (virsh, xl) don't invalidate the PCI caches. Ben accepts this limitation."
- REPLACE "I ran this on a nested Qubes OS 4.4.1 (Rdevel) system. qubes-core-dom0 was built from main fb2b66d8 and from this branch." WITH "I tested qubes-core-dom0 builds from main fb2b66d8 and this branch on nested Qubes OS 4.4.1 (Rdevel)."
- REPLACE "The table shows medians with min-max of 40 runs per arm." WITH "Listing times are medians (min-max) of 40 runs per arm."
- REPLACE "With this PR, a block listing of sys-usb makes 9 domain XMLDesc calls instead of 447. A PCI listing of dom0 makes 47 libvirt calls the first time and none after, where main makes 93 every time." WITH "A block listing of sys-usb drops from 447 to 9 domain XMLDesc calls. PCI listings of dom0 drop from 93 libvirt calls each to 47 on the first and none thereafter."
- REPLACE "The output of `qvm-block ls`, `qvm-pci ls` and `qvm-usb ls` is identical on main and with this PR. Attaching, detaching and reattaching a block device also gives the same output." WITH "Block, PCI and USB listings match main, as does the output of attaching, detaching and reattaching a block device."
- REPLACE "The new integration test test_012_attachments_after_restarts passes on main and with this PR, and it fails with only Ben's two commits. Six existing TC_00_Devices_PCI tests fail on main and here alike." WITH "The new `test_012_attachments_after_restarts` passes on main and this PR but fails with only Ben's two commits. The same six existing `TC_00_Devices_PCI` tests fail on both main and this PR."

### Reader

1. This PR speeds up block and PCI device listings by reducing repeated libvirt queries. It rebases Ben's PCI caching work from #855 and changes block listings to look up all attachments in one pass.

2. Users running `qvm-block ls` with many devices on one backend wait while the same running qubes are scanned repeatedly. PCI listings also repeat XML reads, though the text doesn't say how much delay users see.

3. qubesd caches dom0's PCI inventory and node XML for its lifetime. It caches each running qube's PCI attachments until an attach, detach or shutdown event. Block listings share one attachment lookup per invocation. AdminVM also gets a read-only `virt_mode` of `"pv"`.

4. The PCI cache avoids repeated reads while allowing qubesd to refresh attachments after changes it knows about. The block lookup avoids repeated scans without keeping state between listings. The text explains why the configured virtualization mode is unreliable, but not why AdminVM needs a `virt_mode` property.

5. I'd check whether a PCI device added or removed while qubesd is running can leave the inventory stale, and whether failed or partial attachment changes invalidate the right cache. I'd also check that block listings still report the correct frontend for every device. Before merging, I'd want Ben's signatures and the four failing tests addressed at the commit that breaks them.

6. I skimmed or would have skipped:

   - “Ben's two block commits are left out, as he asked.”
   - “Builds on QubesOS/qubes-core-admin#855.”
   - “Written with AI assistance: Ben Grande wrote his two commits; Claude Fable 5.1 wrote the block commits and their tests (16 Dec); Claude Opus 5.5 wrote the other commits of ours, rebased Ben's two commits, ran the tests and the benchmarks; Claude Opus 5.5 wrote this text; GPT 6.3 Astra reviewed the plan, the patches and the tree's shape, and cut this text; nothing was checked by hand.”

7. Yes. I'd want to see the measured improvement for block and PCI listings separately, the device and qube counts, and whether the tests exercised cache invalidation after changing assignments while a qube was halted.

## title.txt

Cut text: `/srv/lanes/council/PERF-855-BEN-qubespr-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is a performance improvement for listing PCI and block devices. The author considers it low priority.

2. Not stated.

3. It aims to make PCI and block device listings faster. How it does that is not stated.

4. Not stated.

5. What accounts for the delay? How much faster are both listings on real hardware? Do they still return the same devices, properties and attachment information?

6. None.

7. Yes. I'd want to see the before and after measurements and checks that the listings still match. No testing section is visible.
