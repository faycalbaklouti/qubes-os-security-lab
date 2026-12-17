# finding-01: privcmd ioeventfd on a PV backend maps the guest's ioreq page over a dom0 RAM page

**Component:** QubesOS/linux-next `qubes-dev`, commit `625da9654a88` ("xen/privcmd: fix ioeventfd crash under PV domain"), `drivers/xen/privcmd.c` `alloc_ioreq()` and `privcmd_ioctl_mmap_resource()`, helper `xen_remap_domain_mfn_array_kernel()` in `arch/x86/xen/mmu_pv.c`. Branch tip `3d13cb0c61f3`.

**Shipped:** no. The commit is only on the development branch; `qubes-linux-kernel` (main 7.3.9, stable-6.18 6.18.68) carries no such patch, and no shipped Qubes kernel even builds privcmd ioeventfd (`CONFIG_XEN_PRIVCMD_EVENTFD` depends on `CONFIG_XEN_VIRTIO`, which every Qubes dom0 and VM kernel config disables; checked in the dom0 6.18.66-2 config and the VM kernels 6.18.66-2, 7.3.9-1 and 7.3.9-101 on perf3bm).

**Who uses the path:** the VirtIO-GPU frontend (`qubes-vhost-frontend`) registers an ioeventfd for every guest it serves (`XenMmio::new` -> `set_ioeventfd`). Qubes dom0 is always a PV domain, so whenever the frontend runs in dom0 this PV branch runs once per guest device. The developer added the branch because the mainline code oopses in a PV domain (it treats the `PRIV_VMA_LOCKED` sentinel as a page array).

## What the code does

In a PV domain, `XENMEM_acquire_resource` returns machine frame numbers. `privcmd_ioctl_mmap_resource()` now stores the first one in `vma->vm_pgoff`, and `alloc_ioreq()` maps that machine frame into the kernel at `pfn_to_kaddr(vm_pgoff)`:

```c
xen_pfn_t pfn = vma->vm_pgoff;            /* a machine frame number in PV */
num = xen_remap_domain_mfn_array_kernel((unsigned long)pfn_to_kaddr(pfn),
                                        &pfn, 1, &err, PAGE_KERNEL, ioeventfd->dom);
kioreq->ioreq = (struct ioreq *)(pfn_to_kaddr(pfn));
```

`pfn_to_kaddr()` is the direct-map address of the pseudo-physical frame with that number, so the call rewrites dom0's direct-map PTE for whichever dom0 page happens to have the same number as the guest's machine frame. That page loses its kernel mapping and the kernel sees the guest's ioreq page in its place. `ioreq_free()` never removes the mapping, so it outlives deassign, ioreq server destruction and the guest.

The same commit also moved `mmap_write_unlock()` above the reads of `vma->vm_private_data` and `vma->vm_pgoff`, so a concurrent `munmap()` can free the VMA while it is read (source reading; not run).

## What was shown

Evidence tier: nested lab (Xen 4.19.6-9 from the Qubes R4.3 security-testing dom0 repository, `xen-hypervisor-4.19.6-9.fc41`, in a KVM VM on the lab host; KSM off at L0; PV dom0 and PVH guest both run the qubes-dev tip kernel built with KFENCE, lockdep, DEBUG_LIST, DEBUG_VM and `slub_debug=FZPU`). The harness is a small C program that sets up an ioreq server, maps its page, binds the ports and assigns an ioeventfd as the frontend does, plus a test-only kernel module that reports dom0's direct-map PTE and p2m entry for a frame. A paused filler guest uses up Xen's free memory above 2 GiB so that the next guest's ioreq page gets a machine frame whose number is also dom0 RAM; without the filler the frame number lay above dom0's RAM and the alias landed on an unused direct-map slot (first runs, same boot of the stock kernel).

| Arm | Kernel | Kicks from the guest's QUEUE_NOTIFY writes | dom0 direct map for the colliding frame after assign | after deassign and server destroy | after `xl destroy` of the guest |
|---|---|---|---|---|---|
| 1 stock | tip `3d13cb0c61f3` | 3 of 3 | pfn 0x1b02ef (dom0 RAM, p2m 0x16766b) now maps machine frame 0x1b02ef, the guest's ioreq page; marker written through the user mapping visible there | unchanged | guest stays as a dying `(null)` domain |
| 2 fixed | tip + prototype fix | 3 of 3 | unchanged (still 0x16766a); the ioreq page is mapped at the fix's own unpopulated page instead | that mapping is removed | guest gone |
| 3 reverted | tip again (fresh boot) | 3 of 3 | pfn 0x1b02ee aliased again; dom0's view of its own page now shows the guest's last MMIO request (address 0x200000050) | unchanged | dying `(null)` domain |

Consequence run (fresh boots): before the assign, the probe fills the free dom0 page with a stand-in pattern for whatever data the frame held; after the assign a dom0 process allocates memory until the kernel hands it exactly that frame.

| | stock tip | fixed |
|---|---|---|
| freshly faulted anonymous page received by the dom0 process | still holds the old data: 511 of 511 words are the stand-in pattern, the kernel never cleared it | all zeros |
| marker in the guest's ioreq page afterwards | overwritten with zeros by dom0's page clear | intact |

So in normal operation of the unfixed code, dom0's kernel writes into a page owned by the guest, reads guest-chosen bytes (the guest's MMIO address and data) as its own memory, and hands dom0 processes pages that were not cleared. Every destroyed guest stays as a dying domain because dom0 keeps a mapping of its page.

Not shown: a guest choosing which dom0 page is aliased, or turning the guest-controlled bytes into control of dom0. Which page is hit depends on the machine frame Xen gives the ioreq page; in this lab a full Xen heap made it hit dom0 RAM.

## Kind and route

A memory-safety bug in unreleased code, not a Qubes security issue today. If it shipped as is, a malicious qube with a VirtIO-GPU device would share one of dom0's RAM pages with Xen and its own MMIO requests: dom0 kernel data would land in a guest-owned page and guest-chosen values in dom0 memory. Route: tracker note plus the prepared report in `bug-report.md` for the developer, sent when the orchestrator decides (EXP-U35 precedent). The mainline oops it tries to fix is root-only and not compiled into any Qubes kernel.

## Prototype fix used for arm 2

`patch/privcmd-pv-ioreq-mapping.diff` (39 insertions, 13 deletions in `drivers/xen/privcmd.c`): read the VMA fields before `mmap_write_unlock()`, map the ioreq frame at the address of a page from `xen_alloc_unpopulated_pages()` (exported, so it works with privcmd built as a module, which is how Qubes ships it; `get_vm_area()` is not exported), and clear that mapping in `ioreq_free()` after the event channels are unbound. Written by Claude Opus 5.5 for the test; the developer may prefer another shape.
