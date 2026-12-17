# privcmd ioeventfd on a PV dom0 maps a guest page over a dom0 RAM page (qubes-dev kernel): two independent runs

On the unreleased R4.4 development kernel, a PV dom0 maps the ioreq page of a guest over one of its own RAM pages when a privcmd ioeventfd is set up for that guest. qubes-vhost-frontend sets one up for every guest it serves. Dom0 then writes into a page that the guest owns, sees the MMIO requests of the guest in what it treats as its own memory, and hands out pages it never cleared. The mapping stays after the guest is destroyed, and the guest stays behind as a dying domain. The same commit also leaves the interval tree of `/dev/xen/privcmd` inconsistent.

No released Qubes OS kernel contains this code. It comes from commit `625da9654a88` on the QubesOS/linux-next `qubes-dev` branch.

Two runs found this independently on 17 December 2026, with separate kernel builds, separate test programs and fresh labs, done by models of two different families. Their folders are copied here unchanged, each with its own README:

| Folder | Run |
|---|---|
| [finder/](finder/README.md) | First run: three boots for the alias, three for the page-clearing check, an earlier boot without the filler guest, and the prototype fix used for arm 2 of both runs |
| [verifier/](verifier/README.md) | Independent repeat: three boots that check the alias, the page clearing and the interval tree, two more stock boots, and side results; its files match its [SHA256SUMS](verifier/SHA256SUMS) |

## What was tested

| Item | Version |
|---|---|
| Kernel, dom0 and guest | QubesOS/linux-next `qubes-dev` `3d13cb0c61f3a1385a5c422e296887a648d35c62` (7.4.0-rc7-next-20261214), built separately for each run |
| Commit under test | `625da9654a880f28b755dded0c7f68cdd3e66c40` "xen/privcmd: fix ioeventfd crash under PV domain" |
| Fixed arm | the same tree plus [finder/privcmd-pv-ioreq-mapping.diff](finder/privcmd-pv-ioreq-mapping.diff) |
| Xen | `xen-hypervisor-4.19.6-9.fc41` from the Qubes R4.3 security-testing dom0 repository |
| Environment | Xen in a KVM virtual machine with 8 GiB and 4 vCPUs, a PV dom0 with 6 GiB, PVH guests; KSM off on the host, so it played no part in the memory results |
| Kernel debugging | KFENCE, lockdep, DEBUG_LIST, DEBUG_OBJECTS and DEBUG_VM in the first run; DEBUG_VM, DEBUG_VM_RB, DEBUG_VM_MAPLE_TREE, UBSAN with UBSAN_SHIFT, KFENCE, lockdep and SLUB_DEBUG in the second; `slub_debug=FZPU` on dom0 |

Commits, packages and checksums of each run: [finder/versions.txt](finder/versions.txt), [verifier/versions.txt](verifier/versions.txt).

## The cause

The commit makes privcmd ioeventfd work in a PV domain, where it used to crash. When privcmd maps a resource such as the ioreq page, the commit stores the first frame that Xen returns in the file offset of the VMA, `vma->vm_pgoff` ([line 836](https://github.com/QubesOS/linux-next/blob/3d13cb0c61f3a1385a5c422e296887a648d35c62/drivers/xen/privcmd.c#L836)). In a PV domain that is a machine frame number. `alloc_ioreq()` then maps the frame at `pfn_to_kaddr()` of that number ([lines 1286-1301](https://github.com/QubesOS/linux-next/blob/3d13cb0c61f3a1385a5c422e296887a648d35c62/drivers/xen/privcmd.c#L1286-L1301)). That is the direct-map address of the dom0 page whose pseudo-physical number equals the machine frame number, so the new entry replaces the one of that dom0 page. `ioreq_free()` never removes it ([lines 1227-1240](https://github.com/QubesOS/linux-next/blob/3d13cb0c61f3a1385a5c422e296887a648d35c62/drivers/xen/privcmd.c#L1227-L1240)).

Whether the number lands on a dom0 RAM page depends on which machine frame Xen gives the ioreq page. The guest doesn't choose it. In both runs, a paused 256 MiB filler guest first used up the free memory of Xen above 2 GiB. The next ioreq page then got a frame whose number is also a dom0 RAM page. In an earlier boot without the filler ([finder/logs/remap-highmem-stock.log](finder/logs/remap-highmem-stock.log)), the frame 0x27eb73 lay above the RAM of dom0 and the mapping landed on an unused direct-map slot. The guest still stayed behind as a dying domain.

## Results: the alias

Each arm booted fresh. A test program set up an ioreq server and an ioeventfd for a running PVH guest, the way qubes-vhost-frontend does, and wrote a marker into the ioreq page.

| Arm | Dom0 page that matches the ioreq frame, after assign | After deassign, server destroy and `xl destroy` |
|---|---|---|
| 1, stock | 0x1b02ef, whose own frame is 0x16766b, now maps 0x1b02ef, the ioreq page of the guest | mapping still there; guest left as a dying `(null)` domain |
| 2, with the prototype fix | 0x1b02ee unchanged; the ioreq page is mapped at the unpopulated page 0x20fffb instead | mapping removed; guest gone |
| 3, stock again | 0x1b02ee aliased again | mapping still there; dying domain |

Both runs got the same pages and the same outcome in every arm. The test module found the marker at byte 3200 of what dom0 treats as its own page (`marker_at=3200`). In arm 3 of the first run, the first word of that page held the address of the last MMIO request of the guest, 0x200000050.

## Results: what dom0 does with the aliased page

Before the assign, the test module filled the free dom0 page with a stand-in pattern for whatever it held. After the assign, a dom0 process allocated memory until the kernel handed it exactly that page.

| Arm | Fresh anonymous page received by the dom0 process | Marker in the ioreq page of the guest afterwards |
|---|---|---|
| 1, stock | not cleared: 511 of 511 words still hold the stand-in | zeroed by dom0 |
| 2, with the prototype fix | all zeros | intact |
| 3, stock again | not cleared: 511 of 511 words | zeroed by dom0 |

Both runs got these results, the first in boots of their own and the second in the same boots as the alias check. The kernel cleared the new page through the aliased address. So the zeros went into the ioreq page of the guest, and the process got the old contents of the dom0 page. The check covers 511 of the 512 words of the page, because the allocating program writes one byte into the last word to fault the page in.

Decisive lines of the first run follow. The second run's are in [its README](verifier/README.md#results-the-alias-three-arms).

Arm 1, stock, [finder/logs/remap-arm1-stock.log](finder/logs/remap-arm1-stock.log):

```
--- scan after deassign and ioreq server destroy
MISMATCH pfn=0x1b02ef va=0xffff8881b02ef000 pte_mfn=0x1b02ef p2m_mfn=0x16766b flags=0x100000000000000(node=0|zone=2) refcount=0 slab=0 buddy=0 reserved=0 marker_at=3200 first_words=0000000000000000 ffffffffffffffff 0000000400000000 0800000000000003
present=1572538 mismatches=1
--- xl list after xl destroy
(null)                                       2     0     2     --p--d     193.9
```

Arm 1, stock, [finder/logs/consequence-arm1-stock.log](finder/logs/consequence-arm1-stock.log):

```
[  144.344138] pvremap_pfn: pfn=0x1b02ef va=0xffff8881b02ef000 kpte_present=1 kpte_mfn=0x1b02ef p2m=0x16766b pfn_valid=1 marker_at=3200
GOT_TARGET_PFN 0x1b02ef after 2658 MiB: a freshly faulted anonymous page; first words 4f4d30444c4f4c44 4f4d30444c4f4c44; non-zero words 511 of 511; stand-in pattern words 511
MARKER_IN_IOREQ_PAGE_NOW 0 (written 0x4b4d303755505845)
```

Arm 2, with the prototype fix, [finder/logs/remap-arm2-fixed.log](finder/logs/remap-arm2-fixed.log) and [finder/logs/consequence-arm2-fixed.log](finder/logs/consequence-arm2-fixed.log):

```
--- scan after deassign and ioreq server destroy
present=1572547 mismatches=0
[   78.588378] pvremap_pfn: pfn=0x1b02ee va=0xffff8881b02ee000 kpte_present=1 kpte_mfn=0x16766a p2m=0x16766a pfn_valid=1 marker_at=-1
GOT_TARGET_PFN 0x1b02ee after 2658 MiB: a freshly faulted anonymous page; first words 0000000000000000 0000000000000000; non-zero words 0 of 511; stand-in pattern words 0
MARKER_IN_IOREQ_PAGE_NOW 0x4b4d303755505845 (written 0x4b4d303755505845)
```

The first three lines come from the remap log and the last two from the consequence log. Arm 3 is in [finder/logs/remap-arm3-reverted.log](finder/logs/remap-arm3-reverted.log) and [finder/logs/consequence-arm3-reverted.log](finder/logs/consequence-arm3-reverted.log).

## Results: the interval tree of `/dev/xen/privcmd`

The line that stores the frame number, `vma->vm_pgoff = pfns[0];`, changes the file offset of a VMA that is already linked in the interval tree of the device file (`mapping->i_mmap`). That tree is sorted by the file offset, and each node keeps the highest end offset of its subtree. The assignment runs with the mmap lock held but not `i_mmap_lock_write()`, and it doesn't take the VMA out of the tree first. So the tree is left inconsistent. The prototype fix still reads the frame from the file offset and keeps this line, so it doesn't cover this problem. Only the second run checked it.

In its second extra stock boot ([verifier/logs/targeted-stock-run2.log](verifier/logs/targeted-stock-run2.log)), the test program mapped two plain VMAs of the device at offsets of one and two pages, then an ioreq page into a third VMA at offset 0. The resource VMA then had a frame number as its offset but stayed first in the tree:

```
[  134.289418] ver_immap_node[0]: vma=ffff888103ac91c0 pgoff=0x27eb93 last=0x27eb93 rb_subtree_last=0x0 expected_sublast=0x27eb93
[  134.304605] ver_immap_node[1]: vma=ffff888103ac8740 pgoff=0x1 last=0x1 rb_subtree_last=0x2 expected_sublast=0x2
[  134.317756] ver_immap_node[2]: vma=ffff888103ac8580 pgoff=0x2 last=0x2 rb_subtree_last=0x2 expected_sublast=0x2
[  134.330948] ver_immap_summary: nodes=3 order_violations=1 subtree_last_violations=1
```

The three arms ran earlier versions of that test program with a different set of mappings. They show no order problem, but one node with a stale end offset on every arm, the fixed one included: `nodes=3 order_violations=0 subtree_last_violations=1` in [arm 1](verifier/logs/arm1-stock.log), [arm 2](verifier/logs/arm2-fixed.log) and [arm 3](verifier/logs/arm3-reverted.log). DEBUG_VM_RB printed no warning in those boots. Nobody tested what the inconsistent tree leads to later, for example in reverse-mapping walks or when the device file is unmapped.

## Where the two runs differ, and what they don't show

The runs differ in the kicks. In the first run, every arm received all three `QUEUE_NOTIFY` kicks of the guest. In the second run, stock arms 1 and 3 received none (`KICKS_RECEIVED 0 of 3`). In arm 1 the guest console stayed empty, and in arm 3 the guest came up but logged no notify write. Only the fixed arm and the first extra stock boot received 3 of 3, and in the second extra stock boot the guest console shows a stack trace and no kick arrived. The cause wasn't found. The alias, the uncleared page and the dying domain showed on those same boots, so they don't depend on the kicks.

In the first extra stock boot, the test program served a write of `0xdeadc0de` by the guest while the alias was in place. The test module prints only the first request slot of the page, so these logs don't show that request inside the aliased dom0 page. The served write is the line with `data=0xdeadc0de` in [verifier/logs/targeted-stock-run1.log](verifier/logs/targeted-stock-run1.log).

[verifier/harness/ver_immap.c](verifier/harness/ver_immap.c) is the version of the interval-tree program that ran in the second extra stock boot. The three arms and the first extra boot used earlier versions, which aren't in this folder.

The first run keeps its build, image, boot and test scripts in [its harness folder](finder/harness/). This folder has the test programs and the test module of the second run, but not its lab build and boot scripts.

The logs of the second run also hold side results, and this page claims no security impact for them. They cover the virtio transport feature bits, a shift-count warning when building `drivers/vdpa/vdpa.c`, gntdev maps of 524288 pages and more, and a user-space check of the grant-table fixes on the branch. [The README of that run](verifier/README.md#other-results-in-these-logs) describes them. They stay in our tracker and aren't part of the issue for this page.

Neither run shows any of the following:

- A guest choosing which dom0 page gets aliased, or turning the alias into control of dom0 or a read of dom0 data.
- The real qubes-vhost-frontend and qubes-virtgpu-host. Neither program ran here. Both READMEs say they are not used in Qubes yet, and the frontend says it is meant for the coming VirtIO-GPU technical preview.
- Bare metal.
- The read of the VMA after the mmap lock is released in `alloc_ioreq()` ([line 1275](https://github.com/QubesOS/linux-next/blob/3d13cb0c61f3a1385a5c422e296887a648d35c62/drivers/xen/privcmd.c#L1275)), which the same commit introduced. It was found by reading only.
- Three kernel warnings in the first three seconds of every boot, with and without the fix and before any test: two from `include/linux/pgtable.h` and one from `mm/slub.c`. Nobody looked into them.

## Upstream

Val Packett sent an earlier version of this change to xen-devel and LKML on 8 July 2026, as [[PATCH] xen: privcmd: fix ioeventfd crash under PV domain](https://lore.kernel.org/all/20260708082934.16038-1-val@invisiblethingslab.com/). That version stores the frame in `vm_pgoff` and maps it at `pfn_to_kaddr()` in the same way. It got a Reviewed-by and went into the xen-tip tree. On 5 August it was [dropped again](https://lore.kernel.org/all/affa78c9-4c19-460d-89a1-0e84cada1c52@suse.com/), because the module used `init_mm`, which isn't exported. The `qubes-dev` commit is the reworked version, with a helper in `arch/x86/xen/mmu_pv.c` as [suggested in that thread](https://lore.kernel.org/all/fe27f316-2330-4f7b-bcba-c49677eae70b@suse.com/). No reply in those threads mentions the aliasing. Neither version is in mainline or linux-next: the `qubes-dev` commit adds these lines on top of next-20261214.

## Files

| Path | Content |
|---|---|
| [finder/README.md](finder/README.md) | the page of the first run |
| [finder/logs/remap-arm1-stock.log](finder/logs/remap-arm1-stock.log), [finder/logs/remap-arm2-fixed.log](finder/logs/remap-arm2-fixed.log), [finder/logs/remap-arm3-reverted.log](finder/logs/remap-arm3-reverted.log) | first run: the three alias arms |
| [finder/logs/consequence-arm1-stock.log](finder/logs/consequence-arm1-stock.log), [finder/logs/consequence-arm2-fixed.log](finder/logs/consequence-arm2-fixed.log), [finder/logs/consequence-arm3-reverted.log](finder/logs/consequence-arm3-reverted.log) | first run: the three page-clearing arms |
| [finder/logs/remap-highmem-stock.log](finder/logs/remap-highmem-stock.log) | first run: an earlier stock boot without the filler guest |
| [finder/harness/pvioreq.c](finder/harness/pvioreq.c) | sets up the ioreq server, ports and ioeventfd as the frontend does, serves the other ioreqs, counts kicks |
| [finder/harness/pvremap_probe.c](finder/harness/pvremap_probe.c), [finder/harness/Kbuild](finder/harness/Kbuild) | test-only module: compares dom0 direct-map entries with the p2m and fills the stand-in |
| [finder/harness/memhog.c](finder/harness/memhog.c) | allocates until the kernel hands it a given page, then checks that page |
| [finder/harness/](finder/harness/) | also the kernel build, lab image, boot and test scripts |
| [finder/privcmd-pv-ioreq-mapping.diff](finder/privcmd-pv-ioreq-mapping.diff) | the prototype fix used for arm 2 of both runs |
| [finder/versions.txt](finder/versions.txt) | commits, packages, kernel options and SHA-256 sums of the first run |
| [verifier/README.md](verifier/README.md) | the page of the second run |
| [verifier/logs/arm1-stock.log](verifier/logs/arm1-stock.log), [verifier/logs/arm2-fixed.log](verifier/logs/arm2-fixed.log), [verifier/logs/arm3-reverted.log](verifier/logs/arm3-reverted.log) | second run: alias, page clearing and interval tree in each arm, plus the side checks |
| [verifier/logs/targeted-stock-run1.log](verifier/logs/targeted-stock-run1.log), [verifier/logs/targeted-stock-run2.log](verifier/logs/targeted-stock-run2.log) | second run: two more stock boots with the `0xdeadc0de` write, the interval-tree order and the gntdev sizes |
| [verifier/logs/vdpa-compile.log](verifier/logs/vdpa-compile.log), [verifier/logs/gnttab-ver.log](verifier/logs/gnttab-ver.log) | second run: side results |
| [verifier/harness/ver_ioreq.c](verifier/harness/ver_ioreq.c) | sets up the ioreq server, event channels and ioeventfd as the frontend does, serves the other ioreqs, counts kicks |
| [verifier/harness/ver_probe.c](verifier/harness/ver_probe.c), [verifier/harness/Kbuild](verifier/harness/Kbuild) | test-only module: compares dom0 direct-map entries with the p2m, fills the stand-in, walks the interval tree |
| [verifier/harness/ver_alloc.c](verifier/harness/ver_alloc.c) | allocates until the kernel hands it a given page, then checks that page |
| [verifier/harness/ver_immap.c](verifier/harness/ver_immap.c) | the interval-tree mappings, in the version of the second extra stock boot |
| [verifier/harness/ver_gntdev_shift.c](verifier/harness/ver_gntdev_shift.c) | gntdev map, notify and unmap at large sizes |
| [verifier/versions.txt](verifier/versions.txt), [verifier/SHA256SUMS](verifier/SHA256SUMS) | commits, Xen package and debug options of the second run, and its checksums |

`$LAB` and `$HARNESS` in the scripts and logs stand for the lab and harness directories.

## Models

The table lists the model of each step, counted from the assistant messages in the session transcripts.

<!-- models: QubesOS/qubes-issues -->
<details><summary>Models used for each step</summary>

| Step | Model | Transcript |
|---|---|---|
| finding, first harness, prototype fix, first run and its README | Claude Opus 5.5 | 159 of 159 assistant messages |
| independent verification: kernel builds, test programs, lab runs, the interval-tree finding and the side checks | Gemini 4 Neon, with Gemini 4 Carbon as fallback | 55 Gemini 4 Neon and 11 Gemini 4 Carbon messages, 3 of which ended in a provider error; no Claude message |
| README of the second run | Claude Opus 5.5 | 24 assistant messages, 2 of which ended in a provider error |
| kind, priority and routing: one `[sec:low]` issue on QubesOS/qubes-issues, no PR | Gemini 4 Neon | 18 assistant messages |
| duplicate check, this page and the issue text | Claude Opus 5.5 | every assistant message |
| review of the plan and of the issue text | GPT 6.3 Astra | council records: one critique of the plan (3 blocking points, all answered), then a cut pass and a reader test on the issue title and text (12 cuts, clean) |

The verification notes of the second run give higher counts, 477 messages for the first run and 110 or more and 33 for its own two models. They probably counted differently. Either way the two runs come from different model families.

</details>
<!-- /models: QubesOS/qubes-issues -->

Models used: finding, first harness, prototype fix and first test runs by Claude Opus 5.5, independent verification and its test runs by Gemini 4 Neon with Gemini 4 Carbon as fallback, the README of the second run by Claude Opus 5.5, kind and priority judgement by Gemini 4 Neon, duplicate check, this page and the issue text by Claude Opus 5.5, review of the plan and of the issue text by GPT 6.3 Astra.

Written with AI assistance: AI models found the bug, tested it in two independent runs and wrote this page from the logs in this folder, with no step done by hand.
