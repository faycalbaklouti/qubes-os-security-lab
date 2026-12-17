### Qubes OS release

R4.4 development kernel branch, not in any release: QubesOS/linux-next `qubes-dev` at `3d13cb0c61f3`.

### Brief summary

A malicious qube with a VirtIO-GPU device can get its own MMIO requests into a RAM page that dom0 uses, and dom0 then writes into a page the qube owns. This needs the unreleased R4.4 VirtIO-GPU stack with the frontend in dom0. It also needs a memory layout where the machine frame number of the ioreq page is also the number of a dom0 RAM page. A test with Xen running inside a virtual machine showed both effects. It did not show a takeover of dom0.

On a PV backend such as dom0, registering a privcmd ioeventfd maps the ioreq page of the guest over a RAM page that dom0 itself uses. qubes-vhost-frontend does this for every guest it serves. Dom0 then writes into a page the guest owns, reads the MMIO requests of the guest as its own memory, and hands out pages it never cleared. Each destroyed guest also stays behind as a dying domain.

The cause is commit `625da9654a88` ("xen/privcmd: fix ioeventfd crash under PV domain"). In a PV domain, `vma->vm_pgoff` holds the machine frame number returned by the hypervisor. `alloc_ioreq()` maps that frame at `pfn_to_kaddr(vm_pgoff)`. That is the direct-map address of the dom0 page whose pseudo-physical number equals the machine frame number. Nothing unmaps it later.

### Steps to reproduce

1. Boot Xen with a PV dom0 running the `qubes-dev` kernel with `CONFIG_XEN_PRIVCMD_EVENTFD=y`, and create a PVH guest.
2. Create an ioreq server for the guest and map its ioreq page with `IOCTL_PRIVCMD_MMAP_RESOURCE`.
3. Enable the server, bind the vCPU ports, and assign an eventfd with `IOCTL_PRIVCMD_IOEVENTFD`, as qubes-vhost-frontend does.
4. Note the machine frame of the ioreq page. Compare the dom0 direct-map entry for the page with that number against the p2m entry for that page.
5. Deassign the eventfd, destroy the ioreq server, run `xl destroy` on the guest, and run `xl list`.

### Expected behavior

The dom0 direct map stays unchanged. The ioreq page is mapped at an address no other kernel code uses, and that mapping goes away on deassign. The destroyed guest disappears from `xl list`.

### Actual behavior

The dom0 direct-map entry for that page now points to the ioreq page of the guest. It stays that way after deassign and after the guest is gone. The guest remains in `xl list` as `(null)` in the dying state.

When that page number lies in dom0 RAM, dom0 really uses the page of the guest. In the test, the kernel cleared a fresh anonymous page for a dom0 process, but the zeros went into the ioreq page of the guest. The process received the old contents of the page uncleared (511 of 511 words of the stand-in pattern). Reading the page from dom0 also showed the last MMIO request address of the guest. Whether the number lands in dom0 RAM depends on which machine frame Xen gives the ioreq page. In the test it did once a filler guest had used up the free memory of Xen above 2 GiB.

<details><summary><strong>Testing and verification</strong></summary>

The test ran on Xen 4.19.6-9 from the R4.3 security-testing dom0 repository, inside a KVM virtual machine with KSM off on the host. The PV dom0 and the PVH guest both ran the `qubes-dev` tip kernel with KFENCE, lockdep, DEBUG_LIST and DEBUG_VM enabled. A small C program set up the ioreq server and the ioeventfd the way the frontend does, and a test-only module reported the dom0 direct-map entries. The guest wrote `QUEUE_NOTIFY` three times, and each arm received all three kicks.

| Arm | Direct map after assign | After `xl destroy` |
|---|---|---|
| tip | dom0 page 0x1b02ef maps the ioreq page of the guest | guest left as a dying domain |
| tip with the change below | unchanged | guest removed |
| tip again (change reverted) | dom0 page 0x1b02ee maps the ioreq page of the guest | guest left as a dying domain |

With the change below, the same page-clearing test gave the dom0 process an all-zero page, and the ioreq page of the guest kept its contents. Full commands, logs and the harness are at PROOF_URL.

</details>

<details><summary>Decisive lines: tip, before assign, after assign, and after the dom0 allocation</summary>

```
pvremap_user: uva=0x7f18dc03b000 user_pte_mfn=0x1b02ef direct_map_va_of_pfn_equal_to_that_mfn=0xffff8881b02ef000 kpte_present=1 kpte_level=1 kpte_mfn=0x16766b p2m_of_that_pfn=0x16766b marker_at=-1
pvremap_pfn: pfn=0x1b02ef va=0xffff8881b02ef000 kpte_present=1 kpte_mfn=0x1b02ef p2m=0x16766b pfn_valid=1 marker_at=3200
GOT_TARGET_PFN 0x1b02ef after 2658 MiB: a freshly faulted anonymous page; first words 4f4d30444c4f4c44 4f4d30444c4f4c44; non-zero words 511 of 511; stand-in pattern words 511
MARKER_IN_IOREQ_PAGE_NOW 0 (written 0x4b4d303755505845)
(null)                                       2     0     2     --p--d     261.8
```

</details>

<details><summary>Decisive lines: tip with the change below</summary>

```
pvremap_pfn: pfn=0x1b02ee va=0xffff8881b02ee000 kpte_present=1 kpte_mfn=0x16766a p2m=0x16766a pfn_valid=1 marker_at=-1
GOT_TARGET_PFN 0x1b02ee after 2658 MiB: a freshly faulted anonymous page; first words 0000000000000000 0000000000000000; non-zero words 0 of 511; stand-in pattern words 0
MARKER_IN_IOREQ_PAGE_NOW 0x4b4d303755505845 (written 0x4b4d303755505845)
```

</details>

### Additional information

A change that fixed it in the test has three parts. It reads the VMA fields before `mmap_write_unlock()`, which the commit had moved above those reads. It maps the frame at an unpopulated page (`xen_alloc_unpopulated_pages()`) instead of at the direct-map address. It clears that mapping in `ioreq_free()` once the ports are unbound. `get_vm_area()` would also work, but privcmd is usually built as a module and that function isn't exported. The diff is at PROOF_URL. The frontend was qubes-vhost-frontend `2df70bc`.

Mainline is not affected by this mapping. There, privcmd ioeventfd in a PV domain oopses instead, which is what the commit set out to fix. That code is root-only. No shipped Qubes kernel builds it, because `XEN_PRIVCMD_EVENTFD` depends on `XEN_VIRTIO`.

Written with AI assistance: Claude Opus 5.5 found the bug, wrote the harness and the test change, ran the tests and wrote this report.
