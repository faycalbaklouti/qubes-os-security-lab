# Internal Verifier Fact Sheet for Claude Writer & Judge (EXP-U70-F01)

This is an internal handoff document written by the Gemini verifier (`EXP-U70-ver`) for a Claude writer (`claude-fable-5-1` / `claude-opus-5-5`) and the judge. Per the 14 Dec standing rule, Gemini does not author submitted prose, submitted patches, or user-facing proof READMEs.

## Base Opus-authored artifacts from EXP-U70
- Bug report draft (0 FAIL, 0 WARN on style-check): `/srv/qubes-lab/runs/completion-20261212/EXP-U70/finding-01/bug-report.md`
- Tracker note draft: `/srv/qubes-lab/runs/completion-20261212/EXP-U70/finding-01/tracker-note.md`
- Proof README draft: `/srv/qubes-lab/runs/completion-20261212/EXP-U70/proof-for-publish/QubesOS__linux-next__privcmd-pv-ioreq-alias/README.md`
- Prototype diff: `/srv/qubes-lab/runs/completion-20261212/EXP-U70/finding-01/patch/privcmd-pv-ioreq-mapping.diff`

## Verified updates that the Claude writer must incorporate before posting/publishing
1. **New bug in the same commit (`625da9654a88`) — `mapping->i_mmap` interval-tree corruption (AND gap in EXP-U70's prototype fix):**
   - `privcmd_ioctl_mmap_resource()` (`drivers/xen/privcmd.c:836`) executes `vma->vm_pgoff = pfns[0];` in place while `vma` is linked in `/dev/xen/privcmd`'s shared `inode->i_mapping->i_mmap` augmented RB-tree (`mm/vma.c:284-293`, `mm/interval_tree.c:16-19,82-110`), without holding `i_mmap_lock_write(mapping)` and without removing/reinserting the VMA.
   - Live proof on stock `3d13cb0c61f3` (`logs/targeted-stock-run2.log`, boot `aa6502e5-a60d-4234-b66b-02d794b6f7d3`): mapping two `/dev/xen/privcmd` VMAs at offsets 1 and 2 pages then running `xenforeignmemory_map_resource()` on a 3rd VMA (mapped at offset 0) leaves the leftmost RB-tree node with `pgoff=0x27eb93` and `rb_subtree_last=0x0` (expected `0x27eb93`) ahead of nodes with `pgoff=0x1` and `pgoff=0x2` (`order_violations=1 subtree_last_violations=1`).
   - Live proof on `EXP-U70`'s fixed kernel (`logs/arm2-fixed.log`, boot `9e0aa8ec-94c7-4bb4-af46-ed3aaf1a7a89`): `subtree_last_violations=1` still reproduces because `privcmd-pv-ioreq-mapping.diff` kept `vma->vm_pgoff = pfns[0];`.
   - Fix direction for the developer (and if we update the prototype diff): remove `vma->vm_pgoff = pfns[0];` from `privcmd_ioctl_mmap_resource()` completely; obtain the PV MFN in `alloc_ioreq()` under `mmap_read_lock(mm)` by looking up the already-mapped user PTE (`follow_pte()` / page-table walk on `ioeventfd->ioreq`), or store it in `vma->vm_private_data` instead of mutating `vma->vm_pgoff`.
2. **Independent cross-family 3-arm live verification (Google Gemini):**
   - Independent fresh kernel builds (`CONFIG_DEBUG_VM_RB`, `CONFIG_UBSAN`, `CONFIG_KFENCE`, `CONFIG_PROVE_LOCKING`), fresh Xen `4.19.6-9.fc41` rootfs, fresh verifier harness (`ver_probe.ko`, `ver_ioreq`, `ver_alloc`, `ver_immap`) on `KSM=0` KVM host reproduced all three arms:
     - Stock (`arm1-stock.log`): `pfn 0x1b02ef` (`p2m=0x16766b`) aliased to guest MFN `0x1b02ef`, `511/511` uncleared stand-in words (`0x5345435245544430`), guest ioreq page zeroed (`MARKER_AFTER 0`), alias persisted after deassign, dying `(null)` domain after `xl destroy`.
     - Fixed (`arm2-fixed.log`): `pfn 0x1b02ee` untouched (`kpte_mfn=0x16766a == p2m`), ioreq mapped at unpopulated `pfn 0x20fffb`, `KICKS_RECEIVED 3 of 3`, `0/511` non-zero words, marker intact, `mismatches=0`, guest cleanly gone — EXCEPT `ver_immap` still showed `subtree_last_violations=1`.
     - Reverted (`arm3-reverted.log`): all symptoms returned (`pfn 0x1b02ee` aliased, `511/511` uncleared words, `MARKER_AFTER 0`, persistent alias, dying `(null)` domain).
     - Guest kicks + controlled payload on stock (`targeted-stock-run1.log`): `KICKS_RECEIVED 3 of 3`, `USERSPACE_IOREQ vcpu=1 addr=0x2000000d0 data=0xdeadc0de size=4 dir=0`.
3. **Optional developer notes to fold in (non-security, do not open separate issues):**
   - `EXP-U70-F02` (`79610e6d5ed5`): verified live in kernel (`vring_transport_features` cleared bit 62 `VIRTIO_F_QUBES_PAYLOAD_POOL`, bit 60 `VIRTIO_NET_F_RSS`, bit 50 `VIRTIO_NET_F_DEVICE_STATS`) and at compile time (`drivers/vdpa/vdpa.c:556` `-Wshift-count-overflow` on `~0ULL << 64`).
   - `EXP-U70-ver-NEW-01` (`1abce737b99d` `[XXX]` gntdev `limit = 4,194,304`): verified live 32-bit `int << PAGE_SHIFT` overflows starting at `count = 524,288` (`index = 0xffffffff80000000`, `UNMAP -ENOENT`, `mmap -EINVAL`, and `1,048,576` wrapping to 0 in `SET_UNMAP_NOTIFY` and PV `gntdev_invalidate()`).
4. **Full two-family model record for disclosure & proof page:**
   - Finding, original harnesses, prototype diff, and initial report/README: `Claude Opus 5.5` (`EXP-U70`, 477/477 assistant turns).
   - Independent cross-family verification, `i_mmap`/`vdpa`/`gntdev` discoveries, and independent 3-arm Xen `4.19.6-9` runs: `Gemini 4 Neon` (primary, `xhigh`, 110+ turns including 1 refusal-fallback recovery) and `Gemini 4 Carbon` (33 turns transient provider fallback).
   - Revision + council: fill in the actual Claude writer and critic model names after running the council.
