# XF44-0147 findings: xen/arch/x86/msi.c (r44)

Seven leads. Four are already in our tracker (01, 02, 03, 05) and are listed so the verifier can match them; three are new (04, 06, 07). Under Xen's own policy a compromised device model acting on its own target is an "ordinary bug" (EXP-U39-XEN-FABLE/CLASSIFY.md, question 1), so 01 and 02 are host-crash bugs with a disputed security status, as the earlier lanes recorded.

Evidence tier for everything new here: source reading only. Nothing was run in this lane.

## LEAD X44-0147-01 | xen/arch/x86/msi.c:425 | guest_mask_msi_irq() dereferences desc->msi_desc, which is NULL for a GSI pirq passed as PT_IRQ_TYPE_MSI

Duplicate: EXP-U39 finding-04 ("pt_irq_create_bind() and pt_irq_destroy_bind() (PT_IRQ_TYPE_MSI) dereference NULL desc->msi_desc on a mapped GSI pirq", reproduced live: FATAL PAGE FAULT at 0x2 in guest_mask_msi_irq+0x8 on a release build). Listed for completeness; no new work needed.

- Path: PV stub domain -> `do_domctl` `XEN_DOMCTL_unbind_pt_irq` (common/domctl.c:540) -> `arch_do_domctl` (x86/domctl.c:653-673: `xsm_unbind_pt_irq(XSM_DM_PRIV)`, `irq_access_permitted(currd, irq)`) -> `pt_irq_destroy_bind` (drivers/passthrough/x86/hvm.c:599-611) -> `guest_mask_msi_irq` (msi.c:425). Same for `XEN_DOMCTL_bind_pt_irq` with `XEN_DOMCTL_VMSI_X86_UNMASKED` (hvm.c:395-406).
- What goes wrong (shown): `msi_set_mask_bit(desc, desc->msi_desc->msi_attrib.host_masked, mask);` with `desc` from `domain_spin_lock_irq_desc(d, machine_gsi, ...)`, which only checks `desc != NULL`. An IO-APIC irq has `desc->msi_desc == NULL`. The other callers check it (vmsi.c:476, irq.c:2919).
- Preconditions: HVM qube with a passed-through device that has a legacy IRQ; libxl maps the GSI into the qube and grants it to the stub domain (libxl_pci.c:1397-1405 via 1652-1655). The unbind variant needs no prior bind (shown from code); EXP-U39 saw the bind variant stop at -EBUSY in one setup.
- Decisive observation: hypervisor page fault in `guest_mask_msi_irq` after one unbind_pt_irq with irq_type MSI on the GSI pirq.
- Duplicate search: newest tree (repos/xen 119f9b8f47) still has both calls without a msi_desc check; blame of msi.c:425 is ad28e42bd1 (2015). Tracker: EXP-U39/finding-04.
- r43: same code (msi.c:425, hvm.c same branches).
- Variants: `similar` returned the other mask helpers and VT-d/AMD IOMMU mask functions (not guest-reachable); `query` "dereference of irq descriptor msi_desc without checking it is non-NULL" returned only msi.c helpers, all of whose callers check or are hypervisor-internal.
- Defaults: GSI permission for the stubdom comes from libxl (default for every PCI device with an IRQ); the guest can't change it. iommu enabled for passthrough domains.
- Ratings: defect high (unchecked NULL). Trigger under Qubes defaults medium (needs a compromised stub domain, which the threat model assumes; host crash only).

## LEAD X44-0147-02 | xen/arch/x86/msi.c:608 | MULTI_MSI with an explicit pirq reaches msi_capability_init() with nvec 0 or a non-power-of-two count

Duplicate: EXP-U39 finding-03 ("MAP_PIRQ_TYPE_MULTI_MSI with an explicit pirq skips the count check", host crash with GENERAL PROTECTION FAULT in pci_enable_msi(), reproduced) and test patch EXP-U39-XEN-FABLE/test-changes/0005.

- Path: PV stub domain -> `PHYSDEVOP_map_pirq` type `MAP_PIRQ_TYPE_MULTI_MSI`, `map.pirq >= 0`, `map.entry_nr = 0` (physdev.c:317-352) -> `physdev_map_pirq` (`xsm_map_domain_pirq(XSM_DM_PRIV)`, physdev.c:112) -> `allocate_and_map_msi_pirq` (irq.c:3034-3064) -> `allocate_pirq` (irq.c:2931-2949: the count check runs only for `pirq < 0`) -> `map_domain_pirq` -> `pci_enable_msi` -> `__pci_enable_msi` -> `msi_capability_init(..., nvec = 0)`.
- What goes wrong (shown): msi.c:608 checks only `nvec > dev->msi_maxvec`. `alloc_msi_entry(0)` calls `xmalloc_array(struct msi_desc, 0)`, and `_xmalloc(0)` returns `ZERO_BLOCK_PTR` (xmalloc_tlsf.c:613-614, 0xBAD0BAD0BAD0BAD0 on x86); `INIT_LIST_HEAD(&entry->list)` (msi.c:487) then writes through it, a non-canonical address. `multi_msi_enable(control, 0)` also puts an all-ones QSIZE into the device. Inferred: a count such as 3 gives 3 descriptors but QSIZE for 2 vectors (`fls(3) - 1`), and the release build has no check at msi.c:219.
- Preconditions: HVM qube with a passed-through MSI-capable device. Upstream QEMU never sends MULTI_MSI, so only a compromised device model does.
- Decisive observation: general protection fault in `alloc_msi_entry`/`pci_enable_msi` after one map_pirq call.
- Duplicate search: newest tree has the same `allocate_pirq` and `msi_capability_init`; blame msi.c:607 is 93a7810126 (2019). Tracker: EXP-U39/finding-03.
- r43: same code (msi.c:608).
- Variants: `similar` -> `msix_capability_init` (count bounded at msi.c:1070), `vpci init_msi` (dom0 vPCI only); `query` "allocation of an array whose element count comes from a hypercall argument that can be zero" -> xmalloc helpers only.
- Defaults: none optional; `iommu_intremap` is on by default but the check that uses it is skipped too.
- Ratings: defect high. Trigger medium (compromised stub domain, host crash).

## LEAD X44-0147-03 | xen/arch/x86/msi.c:564 | msi_free_irq() frees a descriptor that msixtbl RCU readers may still walk

Duplicate: the MSI-X descriptor free race (H3-xen-boundary p1-0013, EXP-U55 finding-08, mail-08 in XEN-ROUTE-REVIEW-20261217). No new work.

- Path: HVM qube vCPU A clears MSI-X enable -> QEMU in the stub domain sends `PHYSDEVOP_unmap_pirq` per vector -> `unmap_domain_pirq` (irq.c:2510) -> `msi_free_irq` -> `list_del` + `xfree` (msi.c:564-565). vCPU B accesses the MSI-X table -> `msixtbl_read/write` -> `msixtbl_addr_to_desc` walks `pdev->msi_list` under `rcu_read_lock(&msixtbl_rcu_lock)` only.
- Shown: the free path holds pcidevs_lock and the event lock, never an RCU grace period. Inferred: use after free in the walker.
- r43 same; newest tree same (blame 7901b28ea0, 2008).
- Ratings: defect high. Trigger low (a race needing two vCPUs and timing).

## LEAD X44-0147-04 | xen/arch/x86/msi.c:332 | msi_set_mask_bit() updates per-device mask state under only the per-vector irq_desc lock

New.

- Path (MSI-X): HVM qube with two vCPUs writes the vector-control words of two different MSI-X entries of its device -> `msixtbl_write` (vmsi.c:474-481, takes that vector's `desc->lock`) -> `guest_mask_msi_irq` -> `msi_set_mask_bit` (msi.c:339-377). In parallel, `__pci_disable_msix` (msi.c:1124-1151, from the stub domain's unmap_pirq) and `pci_msi_conf_write_intercept` (msi.c:1287) change the same fields under other locks.
- Path (multi-MSI): sibling vectors of one MSI block, each masked/unmasked under its own `desc->lock` (`pt_irq_create_bind`/`pt_irq_destroy_bind` from the stub domain, irq ratelimit/move masking via `.disable`/`.enable`).
- What goes wrong (shown): `ASSERT(spin_is_locked(&desc->lock))` (msi.c:322) is the only lock. Multi-MSI does `mask_bits = pci_conf_read32(mpos); ...; pci_conf_write32(mpos, mask_bits)` (msi.c:332-335) on one register shared by all vectors; two CPUs can each write back a stale word, so one vector's mask bit is lost. MSI-X, when `PCI_MSIX_FLAGS_ENABLE` is clear, saves `maskall = host_maskall`, sets `host_maskall = 1`, temporarily sets ENABLE|MASKALL, then writes `host_maskall = maskall` and `control` back (msi.c:339-377); interleaved calls on two vectors can write back the temporary values. Inferred consequences: a vector Xen believes host-masked stays unmasked in hardware (interrupts delivered while Xen has it masked, for example during an irq move), or MASKALL/host_maskall stays set and the device's MSI-X stays masked.
- Preconditions: MSI-X variant needs the guest to have MSI-X enable cleared in hardware while vectors are mapped (it controls enable through QEMU) and two vCPUs. Multi-MSI needs a multi-vector MSI device and interrupt remapping. Couldn't establish whether QEMU's own ordering prevents the MSI-X interleaving in practice.
- Decisive observation: after concurrent mask writes on two vectors, a mismatch between `msi_attrib.host_masked` (debug key 'M') and the hardware mask bit, or `PCI_MSIX_FLAGS_MASKALL` left set after both calls return.
- Duplicate search: blame msi.c:332 a52867e3e1 (2019), msi.c:344 0dba393db0 (2015); newest tree unchanged; tracker grep for `msi_set_mask_bit` found only covered-clean notes (EXP-U39/covered-clean.md:23, XF44-0290/CHECKLIST.md:107) that did not consider sibling vectors; XSA-237 history touched the same fields.
- r43: same code (msi.c:332, 344).
- Variants: `similar` -> the other mask helpers in msi.c (they all funnel into this function); `query` "read-modify-write of a per-device PCI register shared by several interrupt vectors under a per-vector lock" -> vPCI write helpers (dom0 only) and lock helpers, nothing else guest-reachable.
- Defaults: MSI-X passthrough is the default for sys-net/sys-usb NICs and xHCI; the default vCPU count of sys-net/sys-usb is unknown (not checked in qubes-core-admin); interrupt remapping is on by default.
- Ratings: defect medium (real missing serialisation of shared state). Trigger low (race; impact mostly on the qube's own device; the cross-domain consequence is inferred).

## LEAD X44-0147-05 | xen/arch/x86/msi.c:775 | msix_capability_init() leaves host_maskall set on its error returns

Duplicate: EXP-U39 finding-07 ("host_maskall left set after early MSI-X errors", bug:low, proof `xenproject__xen__msix-host-maskall-leak`). No new work.

- Shown: `msix->host_maskall = 1` at msi.c:775; returns at msi.c:784 (memory not decoded), 794, 828, 858, 883 never restore the value saved at msi.c:760. The guest controls memory decoding through QEMU/pciback COMMAND writes, so the stub domain's map_pirq can hit the -ENXIO path. Consequence (from EXP-U39): later assignment fails with -EBUSY in `pci_reset_msix_state`.
- r43 same (msi.c:781), newest tree same.
- Ratings: defect medium. Trigger low (own device only).

## LEAD X44-0147-06 | xen/arch/x86/msi.c:1313 | pci_msi_conf_write_intercept() sets guest_masked from all mask bits at or above the vector

New.

- Path: guest kernel writes its device's MSI per-vector mask register -> QEMU in the stub domain -> pcifront -> dom0 pciback -> dom0 config write (CF8/CFC `pv/emul-priv-op.c:264` or MMCFG `pv/ro-page-fault.c:332`) -> `pci_conf_write_intercept` (arch/x86/pci.c:98) -> `pci_msi_conf_write_intercept` (msi.c:1295-1322).
- What goes wrong (shown): `entry->msi_attrib.guest_masked = *data >> entry->msi_attrib.entry_nr;` assigns a whole shifted word to `bool guest_masked : 1` (asm/msi.h:104). Conversion to bool gives true whenever any bit at or above `entry_nr` is set, not only bit `entry_nr`. Example: vector 0 unmasked, vector 1 masked (`*data = 0x2`) gives vector 0 `guest_masked = true`. Compare `msi_set_mask_bit` which uses `(u32)1 << entry_nr` correctly (msi.c:333-334). Inferred consequence: the next host mask/unmask cycle (`unmask_msi_irq`, msi.c:418, passes `guest_masked`) keeps a guest-unmasked vector masked, so the guest loses interrupts on its own device.
- Preconditions: multi-vector MSI with per-vector masking (`maskbit`), and dom0 relaying the guest's mask write; whether QEMU and pciback pass the MSI mask-bits register through is unknown.
- Decisive observation: with two MSI vectors, write mask 0x2 through the guest; debug key 'M' shows vector 0 as guest-masked.
- Duplicate search: blame aa7c1fdf9dd (2015, the XSA-129 fix commit); newest tree unchanged (msi.c:1302-1303 in repos/xen); tracker grep for `pci_msi_conf_write_intercept` found only covered-clean entries (EXP-U39/covered-clean.md:32) that did not look at the conversion.
- r43: same code (msi.c:1332).
- Variants: `similar` -> `vpci mask_write` (drivers/vpci/msi.c:171-195, dom0 vPCI only), `msix_write`, `control_write`; `query` "bool bitfield assigned from a shifted mask word without masking to one bit" -> generic bitops only.
- Defaults: dom0-relayed path only; no guest-chosen option involved.
- Ratings: defect medium (clear wrong result). Trigger low (functional only, own device, relay path unknown). Not a security issue on its own; tracker note material.

## LEAD X44-0147-07 | xen/arch/x86/msi.c:141 | memory_decoded() checks the PF's PCI_COMMAND memory bit for an SR-IOV VF

New, low.

- Path: any caller in msi.c that guards VF MSI-X MMIO (`msi_set_mask_bit` msi.c:350, `msix_capability_init` msi.c:780, `__pci_disable_msix` msi.c:1140, `write_msi_msg` via `msix_memory_decoded`, `pci_restore_msi_state` msi.c:1386), reached from HVM MSI-X table writes and the stub domain's map/unmap_pirq.
- What goes wrong (shown): for `dev->info.is_virtfn` the function swaps in the PF's sbdf and returns `PCI_COMMAND & PCI_COMMAND_MEMORY` of the PF (msi.c:135-141). VF BARs are decoded according to the PF's SR-IOV Control `PCI_SRIOV_CTRL_MSE` (and VFE), which `read_pci_mem_bar()` in the same file does check (msi.c:680-687). Inferred: Xen skips the per-vector mask write while VF BARs do decode (falling back to MASKALL), or writes to an undecoded VF BAR.
- Preconditions: an SR-IOV VF assigned to an HVM qube; dom0 owns the PF and its COMMAND register. Qubes does not use SR-IOV VFs by default.
- Decisive observation: with PF memory decoding off and VF MSE on, Xen logs "cannot mask IRQ ... masking MSI-X" for the VF.
- Duplicate search: blame d95b9598a6 (2019) in the newest tree, unchanged; tracker: EXP-U41/covered-clean.md:21 notes Linux pciback uses the same PF check, so this may be intended practice; no earlier lead.
- r43: same (msi.c:135).
- Variants: `similar` -> `msix_memory_decoded`, `vpci modify_decoding`, `read_pci_mem_bar` (correct); `query` returned no other VF decode checks.
- Defaults: SR-IOV assignment off by default (qubes-core-admin has no VF handling by default; unknown for custom setups).
- Ratings: defect low (spec mismatch, may match hardware practice). Trigger low.

## Non-security notes (dom0 only)

- `pci_prepare_msix()` (msi.c:1168) reads `pdev->msix->used_entries` without checking `pdev->msix`, which is NULL for a device without an MSI-X capability (drivers/passthrough/msi.c:36-70). Only dom0 can call `PHYSDEVOP_prepare_msix` (XSM_PRIV).
- Scope note check: "IOMMU mappings and fault handling for device DMA" is not in this file (it's MSI/MSI-X only). "pirq and MSI binding from the stub domain" and "MSI-X table writes from the qube" are correct. EOI from the qube doesn't reach this file except through the irq chip `.end`/`.ack` handlers.
