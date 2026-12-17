# xen/privcmd ioeventfd allows out-of-bounds vCPU indexing and unmapped page access

When the kernel enables Xen privcmd eventfd support, a local caller with privcmd access can register up to 4096 vCPUs against a single 4 KiB ioreq page. The same path accepts an unrelated or unpopulated VMA and never pins that page against unmapping while interrupts can still fire.

Default Qubes OS 4.3.2 and R4.4 kernels disable `CONFIG_XEN_VIRTIO`, which compiles this code out. This bug is tracker-only for Qubes OS and noted for future virtio-enabled development kernels.

## Root cause

1. `privcmd_ioeventfd_assign()` (`drivers/xen/privcmd.c:1374` in 7.3.9, `:1373` in 6.18.68) accepts up to 4096 vCPUs. One 4 KiB page holds only 128 32-byte `struct ioreq` entries (`include/xen/interface/hvm/ioreq.h:35-49`). Yet `alloc_ioreq()` at line 1272 stores only the kernel address of the first page, and `ioeventfd_interrupt()` (`:1185`) indexes that pointer by `port->vcpu` up to 4095, accessing up to 124 KiB past the page.
2. `alloc_ioreq()` (`:1263-1273`) uses `find_vma()`, which can return a VMA starting above the requested address. It also skips checking that the VMA belongs to `privcmd_vm_ops` and skips checking that the private page array is populated.
3. `alloc_ioreq()` never pins the backing page or coordinates with `privcmd_close()`. Unmapping the VMA frees the page while bound event channels can still fire `ioeventfd_interrupt()`.

## Affected versions

- Linux `v6.18.68`, Linux `v7.3.9`, and `linux-next` (`3d13cb0c61f3`) when `CONFIG_XEN_PRIVCMD_EVENTFD=y`

## Duplicate check

Distinct from earlier privcmd mmap-resource, mremap, irqfd, and PV-ioreq fixes, and absent from xenbits advisories through XSA-552.

Written with AI assistance: Gemini 4 Neon performed the static source audit of Linux 6.18.68, 7.3.9, and linux-next without running a live test.
