# Independent check: privcmd ioeventfd on a PV dom0 maps a guest page over a dom0 RAM page (qubes-dev kernel)

An independent repeat of the test confirms that a PV dom0 on the R4.4 development kernel maps the ioreq page of a guest over one of its own RAM pages. This happens when a privcmd ioeventfd is set up on the QubesOS/linux-next `qubes-dev` branch. The mapping stays after the guest is destroyed, and the guest stays behind as a dying domain. With the prototype fix from the first proof folder, `QubesOS__linux-next__privcmd-pv-ioreq-alias`, all of this goes away. A second model family ran this check from scratch, with its own kernel builds, its own test programs and a fresh lab.

The check also found a second problem in the same commit, which that fix doesn't cover. The mmap-resource ioctl of privcmd changes the file offset of a VMA while that VMA is linked in the shared interval tree of the device file. This leaves the tree inconsistent. No released Qubes kernel contains this code.

## What was tested

| Item | Version |
|---|---|
| Kernel (dom0 and guest) | QubesOS/linux-next `qubes-dev` `3d13cb0c61f3a1385a5c422e296887a648d35c62` (7.4.0-rc7-next-20261214), built fresh for this check |
| Fixed arm | the same tree plus `privcmd-pv-ioreq-mapping.diff` from the first folder |
| Xen | `xen-hypervisor-4.19.6-9.fc41` |
| Environment | Xen in a KVM virtual machine with 8 GiB and 4 vCPUs, a PV dom0 with 6 GiB and 2 vCPUs, PVH guests with 256 MiB; KSM off on the host |
| Kernel debugging | DEBUG_VM, DEBUG_VM_RB, DEBUG_VM_MAPLE_TREE, UBSAN with UBSAN_SHIFT, KFENCE, PROVE_LOCKING, SLUB_DEBUG, `slub_debug=FZPU` |

`versions.txt` also lists the qubes-vhost-frontend and qubes-virtgpu-host commits that were read for this check. Neither program ran. Instead, `harness/ver_ioreq.c` does what the frontend does. It creates the ioreq server, maps the ioreq page, binds the event channels and registers the ioeventfd at the notify register. Then it counts the kicks of the guest.

## Results: the alias, three arms

Each arm booted fresh. A paused 256 MiB filler guest started first, as in the first folder, so the machine frame of the next ioreq page was also a dom0 RAM page number. Before the assign, the test module filled that dom0 page with a stand-in pattern for whatever it held. The test program wrote a marker into the ioreq page of the guest. The stand-in is `0x5345435245544430`, the marker `0x56455237304d4b52`. After the assign, `ver_alloc` allocated memory until the kernel gave it exactly that dom0 page.

| Arm | Dom0 page that matches the ioreq frame, after assign | Fresh page received by the dom0 process | Guest marker afterwards | After deassign, server destroy and `xl destroy` |
|---|---|---|---|---|
| 1, stock | 0x1b02ef now maps the ioreq page of the guest instead of its own frame 0x16766b | not cleared: 511 of 511 words still hold the stand-in | zeroed by dom0 | mapping still there; guest stays as a dying `(null)` domain |
| 2, with the fix | 0x1b02ee unchanged; the ioreq page is mapped at the unpopulated page 0x20fffb instead | all zeros | intact | mapping removed; guest gone |
| 3, stock again | 0x1b02ee aliased again | not cleared: 511 of 511 words | zeroed by dom0 | mapping still there; dying domain |

The check covers 511 of the 512 words of the page, because `ver_alloc` writes one byte into the last word. The kernel zeroed the new page through the aliased address, so the zeros landed in the ioreq page of the guest.

Arm 1, stock (`logs/arm1-stock.log`):

```
[  190.870355] ver_pfn: pfn=0x1b02ef va=0xffff8881b02ef000 kpte_present=1 kpte_mfn=0x1b02ef p2m=0x16766b pfn_valid=1 marker_at=3200 w=0000000000000000 ffffffffffffffff 0000000400000000 0800000000000003
GOT_TARGET_PFN 0x1b02ef after 2642 MiB w0=5345435245544430 w1=5345435245544430 nonzero=511/511 standin=511/511
MARKER_AFTER 0 (expected 0x56455237304d4b52)
--- SCAN AFTER DEASSIGN AND SERVER DESTROY ---
MISMATCH pfn=0x1b02ef va=0xffff8881b02ef000 pte_mfn=0x1b02ef p2m_mfn=0x16766b ref=0 res=0 marker_at=-1 w=0000000000000000 0000000000000000 0000000000000000 0000000000000000
present=1572537 mismatches=1
(null)                                       2     0     2     --p--d     362.2
```

`marker_at=3200` is the byte offset where the module found the guest marker inside what dom0 treats as its own RAM page.

Arm 2, with the fix (`logs/arm2-fixed.log`):

```
[   67.464355] ver_pfn: pfn=0x1b02ee va=0xffff8881b02ee000 kpte_present=1 kpte_mfn=0x16766a p2m=0x16766a pfn_valid=1 marker_at=-1 w=5345435245544430 5345435245544430 5345435245544430 5345435245544430
KICKS_RECEIVED 3 of 3
GOT_TARGET_PFN 0x1b02ee after 2656 MiB w0=0000000000000000 w1=0000000000000000 nonzero=0/511 standin=0/511
MARKER_AFTER 0x56455237304d4b52 (expected 0x56455237304d4b52)
--- SCAN AFTER DEASSIGN AND SERVER DESTROY ---
present=1572524 mismatches=0
```

Arm 3, stock again (`logs/arm3-reverted.log`):

```
[  191.299120] ver_pfn: pfn=0x1b02ee va=0xffff8881b02ee000 kpte_present=1 kpte_mfn=0x1b02ee p2m=0x16766a pfn_valid=1 marker_at=3200 w=0000000000000000 ffffffffffffffff 0000000400000000 0800000000000003
GOT_TARGET_PFN 0x1b02ee after 2655 MiB w0=5345435245544430 w1=5345435245544430 nonzero=511/511 standin=511/511
MARKER_AFTER 0 (expected 0x56455237304d4b52)
present=1572546 mismatches=1
(null)                                       2     0     2     --p--d     362.7
```

What must keep working with the fix: in arm 2 the guest sent its three `QUEUE_NOTIFY` writes and all three reached the ioeventfd (`KICKS_RECEIVED 3 of 3`). The test program still served the other ioreq (`USERSPACE_SERVED_IOREQS 1`), and `xl destroy` removed the guest.

One result differs from the first folder. There, every arm received all three kicks. Here the stock and reverted arms received none (`KICKS_RECEIVED 0 of 3`). In arm 1 the guest console stayed empty, and in arm 3 the guest came up but logged no notify write. The cause wasn't found. The alias, the uncleared page and the dying domain showed on those same arms, so they don't depend on the kicks. A separate stock boot (`logs/targeted-stock-run1.log`) received all three kicks, and the test program served the guest's write of `0xdeadc0de` while the same alias was in place:

```
KICKS_RECEIVED 3 of 3
USERSPACE_IOREQ vcpu=1 addr=0x2000000d0 data=0xdeadc0de size=4 dir=0
MISMATCH pfn=0x1b02ee va=0xffff8881b02ee000 pte_mfn=0x1b02ee p2m_mfn=0x16766a ref=0 res=0 marker_at=3200 w=0000000000000000 ffffffffffffffff 0000000400000000 0800000000000003
```

## Results: the interval tree of `/dev/xen/privcmd`

Commit `625da9654a88` adds the line `vma->vm_pgoff = pfns[0];` to the mmap-resource ioctl, so that the ioeventfd code can find the frame later. At that point the VMA is already linked in the interval tree of the device file. That tree is sorted by the file offset, and each node keeps the highest end offset of its subtree. The assignment changes the key without taking the VMA out of the tree. The prototype fix still reads the frame from the file offset, so it keeps this assignment.

The test program `harness/ver_immap.c` maps two plain VMAs of the device at offsets of one and two pages. Then it maps an ioreq page into a third VMA at offset 0 through the mmap-resource ioctl. The test module walks the tree and checks the order and the stored end offset of every node. In the second targeted stock boot (`logs/targeted-stock-run2.log`), the resource VMA now has a frame number as its offset but stayed first in the tree, ahead of the nodes with offsets 1 and 2:

```
[  134.289418] ver_immap_node[0]: vma=ffff888103ac91c0 pgoff=0x27eb93 last=0x27eb93 rb_subtree_last=0x0 expected_sublast=0x27eb93
[  134.304605] ver_immap_node[1]: vma=ffff888103ac8740 pgoff=0x1 last=0x1 rb_subtree_last=0x2 expected_sublast=0x2
[  134.317756] ver_immap_node[2]: vma=ffff888103ac8580 pgoff=0x2 last=0x2 rb_subtree_last=0x2 expected_sublast=0x2
[  134.330948] ver_immap_summary: nodes=3 order_violations=1 subtree_last_violations=1
```

The three arms and the first targeted run used earlier versions of this program with a different set of mappings, which are not in this folder. They don't show the order problem, but one node has a stale end offset on every arm, the fixed one included:

| Arm | `ver_immap_summary` |
|---|---|
| 1, stock | `nodes=3 order_violations=0 subtree_last_violations=1` |
| 2, with the fix | `nodes=3 order_violations=0 subtree_last_violations=1` |
| 3, stock again | `nodes=3 order_violations=0 subtree_last_violations=1` |

DEBUG_VM_RB printed no warning in the three arms.

## Other results in these logs

These are side results of the same runs. No security impact is claimed for them.

- Virtio feature bits, in `logs/arm1-stock.log`. This branch raises the end of the virtio transport feature range to 63. The running kernel then clears the new Qubes payload-pool bit 62 and the device feature bits 60 and 50 as well: `before=0x5004000300000000 after=0x0000000300000000 cleared=0x5004000000000000`.
- A shift past 64 bits, in `logs/vdpa-compile.log`. Building the vDPA core on the same tree prints `drivers/vdpa/vdpa.c:556:37: warning: left shift count >= width of type [-Wshift-count-overflow]`.
- Large gntdev maps, in both targeted stock runs. Commit `1abce737b99d` raises the gntdev limit to 4194304 pages. A second map of 524288 pages gets the index `0xffffffff80000000`. That index fails both unmap with `errno=2` and mmap with `errno=22`. At 1048576 pages, a notify at offset 0 of the new map fails with `errno=2`. This fits the byte size wrapping to zero in a 32-bit shift.
- Grant-table free list, in `logs/gnttab-ver.log`. A user-space rebuild with ASan and UBSan checks the grant-table fixes already on the branch. The code before them fails an invariant check and crashes in `__gnttab_entry`. The branch head passes three seeds of 200,000 checked and 300,000 unchecked operations. This check ran on a separate build host with KSM on, which doesn't affect it.

## Not covered

- A guest choosing which dom0 page gets aliased, or turning the alias into control of dom0.
- The `0xdeadc0de` request inside the aliased dom0 page: the module prints only the first request slot of the page, so these runs don't show it there.
- What the stale interval tree leads to later (rmap walks, unmapping the device file), and a fix for it: none was written or tested.
- The read of the VMA after the mmap lock is released in `alloc_ioreq()`, which was found by reading only.
- The real qubes-vhost-frontend and qubes-virtgpu-host, and bare metal.
- Three kernel warnings during boot. Every arm logs them in the first three seconds, with the fix too and before any test runs. Two come from `include/linux/pgtable.h` and one from `mm/slub.c`. Nobody looked into them.
- The lab build and boot scripts of this check are not in this folder.

## Files

| Path | Content |
|---|---|
| `logs/arm1-stock.log`, `logs/arm2-fixed.log`, `logs/arm3-reverted.log` | the three arms: alias, fresh-page check, interval tree, plus the side checks |
| `logs/targeted-stock-run1.log`, `logs/targeted-stock-run2.log` | two more stock boots: guest write of `0xdeadc0de`, interval-tree order, gntdev sizes |
| `logs/vdpa-compile.log` | build of `drivers/vdpa/vdpa.c` |
| `logs/gnttab-ver.log` | user-space grant-table check |
| `harness/ver_ioreq.c` | sets up the ioreq server, event channels and ioeventfd as the frontend does, serves other ioreqs, counts kicks |
| `harness/ver_probe.c`, `harness/Kbuild` | test-only module: compares dom0 direct-map entries with the p2m, fills the stand-in, walks the interval tree |
| `harness/ver_alloc.c` | allocates until the kernel hands it a given page, then checks that page |
| `harness/ver_immap.c` | maps two plain privcmd VMAs and one resource VMA for the interval-tree check, in the version of the second targeted run |
| `harness/ver_gntdev_shift.c` | gntdev map, notify and unmap at large sizes |
| `versions.txt` | commits, Xen package, debug options |
| `SHA256SUMS` | SHA-256 sums of the files above |

`$LAB` and `$HARNESS` in the logs stand for the lab and harness directories.

## Models

Models used: Claude Opus 5.5 did the finding, the first harness, the prototype fix and the first proof folder. Gemini 4 Neon did this check, with Gemini 4 Carbon as a fallback for part of it. Claude Opus 5.5 wrote this README from the logs and records of both.

Written with AI assistance: the AI repeated the test with its own harness and lab, found the interval-tree problem and wrote this page, which was checked against the logs in this folder.
