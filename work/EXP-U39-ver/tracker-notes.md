# Planned tracker notes for 11 Xen MSI, MSI-X and IOMMU findings (not posted)

None of these findings is a security issue under the Qubes threat model as our audit rules define it, so each one gets a tracker note only. All 11 are present in Xen 4.19.6-7 as shipped in Qubes R4.3.2 and on Xen staging `8deb1ca947a0` (14 Dec 2026). A fix prototype exists for each finding. Any patch sent upstream would be written again from scratch.

## 01: VT-d multi-vector MSI can overwrite other devices' remapping entries (bug:low)

When Xen sets up a multi-vector MSI on Intel VT-d, `alloc_remap_entry()` returns the last slot of the free block instead of the first. Xen then writes the extra vectors into slots that can belong to other devices. Only a domain with device-model rights (a compromised stub domain) or dom0 can ask for multi-vector MSI. QEMU and libxc never do. In a test run under KVM with emulated VT-d, the live entry for a dom0 device got the source ID of the attacker device, so the hardware would reject interrupts from the dom0 device. The source-ID check stops the attacker from receiving or injecting those interrupts. The effect is lost interrupts for dom0 or another qube. AMD-Vi computes the start index correctly.

## 02: enabling MSI while MSI-X vectors are mapped drops the MSI-X table's write protection (bug:low)

`__pci_enable_msi()` turns off MSI-X with `__pci_disable_msix()` but leaves the old vectors in place. Once the use count reaches zero, Xen removes the MSI-X table and PBA pages from its read-only list while MSI-X vectors still exist. A stub domain that can map the table page can then write to it. Stock Xen allows the write. Patched Xen returns -EBUSY and keeps the page read-only. No effect on other qubes was shown. With interrupt remapping on, rewritten entries still go through the source-ID check. Without remapping, the device could already send any MSI by DMA.

## 03: MULTI_MSI with an explicit pirq number skips the count check (bug:low)

`allocate_pirq()` validates the vector count only when the caller lets Xen pick the pirq. With an explicit pirq and a count of 0, the allocator gets a zero-size array, and the host crashes with a general protection fault. Patched Xen returns -EDOM. Only a compromised stub domain or dom0 can issue this hypercall. Effect: host crash.

## 04: binding a GSI pirq as MSI dereferences a missing MSI descriptor (bug:low)

`pt_irq_create_bind()` with `PT_IRQ_TYPE_MSI` never checks that the pirq is an MSI interrupt. For a GSI pirq it dereferences a NULL MSI descriptor: an assertion failure on the debug build, a page fault on the release build. Patched Xen returns -EINVAL. QEMU binds the INTx line of the device first, so only a compromised stub domain that unbinds it can get here. Effect: host crash.

## 05: MSI-X table registration on an MSI-only device dereferences a NULL pointer (bug:low)

`msixtbl_pt_register()` checks the MSI descriptor but not that the device has MSI-X, then reads `pdev->msix->nr_entries`. A plain-MSI bind with a non-zero table address on a device without MSI-X crashes the host. Patched Xen returns -EINVAL. QEMU passes a table address only for MSI-X, so only a compromised stub domain can do this. The same report notes an unbalanced reference count on unbinds with a zero table address. Effect: host crash.

## 06: basic IOMMU quarantine zeroes host page 0 on the second deassign of an RMRR device (bug:low)

With the default basic quarantine, the second deassign of a device that has an RMRR clears physical page 0. In a test run under KVM with emulated VT-d, the BIOS interrupt vector table bytes became zeros on stock Xen and stayed intact on patched Xen. This can happen in normal use, for example when a qube holding a USB controller with an RMRR stops twice, and no attacker is involved. Xen never gives page 0 to a domain, so no qube memory changes. Nobody has tested firmware paths such as legacy-BIOS resume after the wipe. Xen rejected the `iommu=` option string of that run, so the run used the build-default quarantine mode, which is also the shipped default.

## 07: an early MSI-X setup error leaves the device masked for good (bug:low)

When `msix_capability_init()` fails early (for example with memory decoding off), it leaves `host_maskall` set. From then on every MSI-X control write reads back with MASKALL on, and assigning the device to a new guest fails with -EBUSY until the host reboots. Stock Xen showed this under KVM with emulated VT-d and on AMD under TCG. Patched Xen stays clean. Effect: nobody can pass the device through again until reboot.

## 08: MSI descriptors are freed without RCU while the MSI-X table handlers walk the list (bug:low)

`msi_free_irq()` unlinks and frees an MSI descriptor right away, while the HVM MSI-X table handlers walk the same list under the RCU read lock only. In principle an HVM qube with an assigned MSI-X device could drive both sides at once. Stock Xen survived 15,000 map/unmap cycles and 2,900 guest-driven MSI-X toggles under KVM, whose timing differs from real hardware, so no effect has been shown. A run with a widened race window comes next, before anyone claims an impact.

## 09: deassign leaves a stale MSI-X table entry behind (bug:low)

`deassign_device()` doesn't remove the MSI-X table entry of the old owner, and `msixtbl_find_entry()` doesn't check who owns the device now. After a live detach and reassign, the old owner might reach the MSI-X mask state of the new owner. Nobody has shown this live. In the test run the second guest never started and the MSI-X state didn't change. Precondition: an opt-in live PCI detach from one running qube and attach to another.

## 10: dpci teardown can free state while its softirq is still queued (bug:low)

`pci_clean_dpci_irq()` clears the pirq flags before it returns `-ERESTART`, so the retry skips that pirq. The dpci structure can then be freed while its softirq is still queued. `free_hvm_irq_dpci()` also leaks the girq list entries. Source only, with no stock reproduction.

## 11: the read-only range for the MSI-X PBA can be one page short (bug:low)

`msix_capability_init()` adds the PBA length in longs instead of bytes when it computes the last PBA page. For a device whose PBA crosses a page boundary, the last page stays writable. Source only. The PCI spec makes the PBA read-only for software, so the practical effect is small.

Models used: finding by Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5 and Claude Fable 5.2, verification by Claude Opus 5.5, Claude Fable 5.2 and GPT 6.3 Astra, text by Claude Opus 5.5.

Written with AI assistance.
