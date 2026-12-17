# privcmd ioeventfd on a PV dom0 maps a guest page over a dom0 RAM page (qubes-dev kernel)

When the VirtIO-GPU frontend sets up a device on a PV dom0 running the R4.4 development kernel, dom0 maps the ioreq page of the guest over one of its own RAM pages. The frontend does this through a privcmd ioeventfd, for every guest it serves, on the QubesOS/linux-next `qubes-dev` branch. Dom0 then writes into a page that the guest owns, sees the MMIO requests of the guest in what it treats as its own memory, and hands out pages it never cleared. Every destroyed guest stays behind as a dying domain. No released Qubes kernel contains this code.

## What was tested

| Item | Version |
|---|---|
| Kernel (dom0 and guest) | QubesOS/linux-next `qubes-dev` `3d13cb0c61f3a1385a5c422e296887a648d35c62` (7.4.0-rc7-next-20261214) |
| Fixed arm | the same tree plus `privcmd-pv-ioreq-mapping.diff` |
| Xen | `xen-hypervisor-4.19.6-9.fc41` from the Qubes R4.3 security-testing dom0 repository |
| Environment | Xen in a KVM virtual machine with 8 GiB and 4 vCPUs, a PV dom0 with 6 GiB, PVH guests, KSM off on the host |
| Kernel debugging | KFENCE, lockdep, DEBUG_LIST, DEBUG_OBJECTS, DEBUG_VM, `slub_debug=FZPU` on dom0 |

The cause is commit `625da9654a88`. In a PV domain, `vma->vm_pgoff` holds the machine frame number of the ioreq page. `alloc_ioreq()` maps that frame at `pfn_to_kaddr(vm_pgoff)`, the direct-map address of the dom0 page with the same number. Nothing removes that mapping later.

## Results

Each arm booted fresh. A paused filler guest first used up the free memory of Xen above 2 GiB, so the machine frame of the next ioreq page was also a dom0 RAM page number. The test program then set up an ioreq server for a running PVH guest the way qubes-vhost-frontend does. The guest wrote `QUEUE_NOTIFY` three times, and every arm received all three kicks.

| Arm | Dom0 direct map for the colliding page after assign | After deassign, server destroy and `xl destroy` |
|---|---|---|
| 1, stock tip | page 0x1b02ef (dom0 RAM, machine frame 0x16766b) now maps 0x1b02ef, the ioreq page of the guest | mapping still there; guest stays as a dying `(null)` domain |
| 2, tip with the fix | unchanged; the ioreq page is mapped at an unpopulated page of the fix instead | mapping removed; guest gone |
| 3, stock tip again | page 0x1b02ee aliased again; the dom0 view of that page shows the last MMIO request address of the guest | mapping still there; dying domain |

Consequence run, on fresh boots. Before the assign, a test module fills the free dom0 page with a stand-in pattern for whatever the frame held. After the assign, a dom0 process allocates memory until the kernel hands it exactly that page.

| Arm | Fresh anonymous page received by the dom0 process | Marker in the ioreq page of the guest afterwards |
|---|---|---|
| stock tip | not cleared: 511 of 511 words still hold the old data | zeroed by dom0 |
| tip with the fix | all zeros | intact |
| stock tip again | not cleared: 511 of 511 words | zeroed by dom0 |

The kernel cleared the new page through the aliased direct-map address, so the zeros went into the page of the guest instead.

## Not covered

- A guest choosing which dom0 page gets aliased, or turning the bytes it controls into control of dom0.
- Runs without the filler guest: the frame number then lay above the RAM of dom0 and the alias landed on an unused direct-map slot, which still left a dying domain behind.
- The read of the VMA after the mmap lock is released in `alloc_ioreq()`, which the same commit introduced (found by reading).
- Bare metal: the bare-metal Qubes hosts run Xen 4.19.6-7 and their dom0 kernels cannot be swapped for this test.

## Files

| Path | Content |
|---|---|
| `logs/remap-arm1-stock.log`, `logs/remap-arm2-fixed.log`, `logs/remap-arm3-reverted.log` | the three alias arms |
| `logs/consequence-arm1-stock.log`, `logs/consequence-arm2-fixed.log`, `logs/consequence-arm3-reverted.log` | the three consequence arms |
| `logs/remap-highmem-stock.log` | an earlier stock run without the filler |
| `harness/pvioreq.c` | sets up the ioreq server, ports and ioeventfd as the frontend does, serves non-NOTIFY ioreqs, counts kicks |
| `harness/pvremap_probe.c`, `harness/Kbuild` | test-only module: compares dom0 direct-map entries with the p2m |
| `harness/memhog.c` | allocates until the kernel hands it a given page, then checks that page |
| `harness/*.sh`, `harness/Containerfile.*` | kernel build, lab image, boot and test scripts |
| `privcmd-pv-ioreq-mapping.diff` | the change used for arm 2 |
| `versions.txt` | commits, packages and SHA-256 sums |

`$LAB` in the scripts stands for the directory that holds the kernel tree, the build output and the lab image.

## Models

Models used: Claude Opus 5.5 for the finding, the kernel and frontend review, the harness, the prototype fix, the test runs and this README. The independent verification by another model family is still pending.

Written with AI assistance: the AI found the bug, wrote the harness and the prototype fix, ran every test and wrote this page.