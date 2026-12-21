# XV-017: variants of the leads in X44-0156 to X44-0165

For each of the 28 distinct defects not refuted in VERIFY.md, I ran one `xenidx.py similar` on the function and two `xenidx.py query --tree r44` runs describing the pattern, all with `-k 10`. Raw output is in `variants/V01.txt` to `variants/V28.txt`, next to this file. I read the top hits in the code; the new locations follow, then a table of the searches that found nothing new.

## LEAD V-017-01 | xen/drivers/passthrough/vtd/intremap.c:406 | io_apic_read_remap_rte() indexes apic_pin_2_ir_idx[apic][pin] with a pin derived from an unchecked register number
VERDICT V-017-01: code-note

This is the VT-d form of X44-0156-03. `ioapic_pin = (reg - 0x10) / 2` (399) indexes `apic_pin_2_ir_idx[apic]`, a slice of one flat array holding every IO-APIC's pins (59-88), with no bound against `nr_ioapic_entries[apic]`. The only caller-chosen register comes from dom0's `PHYSDEVOP_apic_read` (XSM_PRIV). Effect: a read past the slice, into the next IO-APIC's pins or past the array, with the result used as an IRTE index (409-414). dom0 only. Found by `similar` (V03) and query (V28).

## LEAD V-017-02 | xen/arch/x86/io_apic.c:2230 | ioapic_guest_write() turns dom0's register number into a pin without a bound, then uses it for irq_to_desc() and the remapped read
VERDICT V-017-02: code-note

The only checks are `reg >= 0x10` and even (2227-2228). Then `pin = (reg - 0x10) >> 1` (2230), and `apic_pin_2_gsi_irq()` returns `io_apic_gsi_base(apic) + pin` when no MP entry matches (2182-2193). `irq_to_desc(irq)` (2261) and `io_apic_read(apic, 0x10 + 2 * pin)` (2281) follow with that value. Reached only through `PHYSDEVOP_apic_write` (XSM_PRIV), so dom0 only. Effect: an `irq_desc` access past the array in Xen. Found while checking the X44-0156-03 callers (V03).

## LEAD V-017-03 | xen/drivers/passthrough/vtd/iommu.c:1075 | VT-d fault throttling looks up the raw fault source ID, so faults tagged with a PCIe-to-PCI bridge alias never stop the device
VERDICT V-017-03: needs-lab

`__do_iommu_page_fault()` passes `PCI_BUS/PCI_DEVFN(source_id)` to `pci_check_disable_device()` (1075-1076). Its `pci_get_real_pdev()` only tries phantom strides (pci.c:529-546). Devices behind a PCIe-to-PCI bridge may send DMA tagged with the bridge's secondary bus and devfn 0, which is why `domain_context_mapping()` maps that alias (vtd/iommu.c:1814-1828). When no pdev sits at the alias, no fault count is kept and the device is never stopped. AMD maps the event's device ID back to every BDF using it (iommu_init.c:576-579), so this is VT-d only.

Reach: an Intel host with a conventional PCI device behind a PCIe-to-PCI bridge passed to a qube; the qube can program the device to fault without end. Effect: an unthrottled fault stream, which together with X44-0164-03 may keep one CPU in the fault tasklet. Test: as described under X44-0164-03. Found by query V14 ("fault source id that does not resolve to a device...") and V22.

## LEAD V-017-04 | xen/common/domctl.c:492 | XEN_DOMCTL_set_target looks up and type-checks the target domain before xsm_set_target()
VERDICT V-017-04: code-note

The handler returns -ESRCH for an absent target, -EINVAL for itself and -EOPNOTSUPP for a non-HVM target before `xsm_set_target(XSM_PRIV)` (492-503). A non-control caller that names its own domain in `op->domain` passes the main lookup (370-372), so it gets -ESRCH, -EOPNOTSUPP or -EPERM for an absent, PV or HVM target: the information a89ca78901 meant to hide from domctl callers. Any qube can already learn the same from memory ops (-ESRCH at memory.c:1707-1709, and -EACCES from `xatp_permission_check()` for non-translated targets before XSM, 1259-1260), so nothing new leaks. Hardening consistency only. Found by query V11.

## LEAD V-017-05 | xen/common/domctl.c:518 | XEN_VM_EVENT_GET_VERSION answers 0 for any existing domain with no XSM check
VERDICT V-017-05: code-note

The sub-op runs with "No XSM check" (514-521), and `vm_event_domctl()` returns 0 for it (vm_event.c:599-603). A non-control caller gets 0 for an existing domain and -EPERM for an absent one (370-372). This discloses domain existence only, which memory ops already reveal. vm_event is built in Qubes (`CONFIG_MEM_ACCESS=y`). Found while checking V11 hits.

## LEAD V-017-06 | xen/arch/x86/domctl.c:621 | XEN_DOMCTL_bind_pt_irq returns -EINVAL for non-HVM targets before xsm_bind_pt_irq()
VERDICT V-017-06: code-note

`if ( !is_hvm_domain(d) ) break;` with -EINVAL (620-622) runs before `xsm_bind_pt_irq(XSM_DM_PRIV)` (624). That gives any caller the PV-or-HVM type of an existing domain, already available from memory ops. r43 has the same order (domctl.c:538-540). Found from V11.

## LEAD V-017-07 | xen/arch/x86/domctl.c:659 | XEN_DOMCTL_unbind_pt_irq returns -EINVAL for non-HVM targets before xsm_unbind_pt_irq()
VERDICT V-017-07: code-note

Same order as V-017-06 (656-664). The `domain_pirq_to_irq()` before the check is a radix-tree lookup, so it has no bounds issue. Found from V11.

## LEAD V-017-08 | xen/arch/x86/domctl.c:696 | XEN_DOMCTL_ioport_mapping fails and logs for non-HVM targets and bad ranges before xsm_ioport_mapping()
VERDICT V-017-08: code-note

It returns -EOPNOTSUPP with a `XENLOG_G_ERR` printk for PV targets (695-700), and -EINVAL with a printk naming the domid for bad ranges (702-710), both before `xsm_ioport_mapping(XSM_DM_PRIV)` (712). That is the same PV-or-HVM oracle plus log lines that any qube can trigger, under the guest log rate limit. Found from V11.

## LEAD V-017-09 | xen/drivers/passthrough/vtd/intremap.c:635 | intel_setup_hpet_msi() reserves an IRTE but leaves it zero after releasing intremap.lock
VERDICT V-017-09: refuted

This has the shape of X44-0163-03: `alloc_remap_entry(iommu, 1)` under the lock (634-644), with the entry written later, and a zero entry looks free (255). But `intel_setup_hpet_msi()` is `__init` (625) and runs during boot HPET setup, before any domain can set up interrupts, so no allocation can race it. Found by query V21.

## LEAD V-017-10 | xen/common/memory.c:1156 | xenmem_add_to_physmap_batch() checked for the XSA-537 deferred-flush pattern
VERDICT V-017-10: refuted

The batch loop (1141-1165) never sets `iommu_dont_flush_iotlb`; that happens only in `xenmem_add_to_physmap()`. So each `xenmem_add_to_physmap_one()` flushes through the normal map and unmap paths, and there is no deferred narrow flush to repeat XSA-537. Found by `similar` V06.

## Searches with no new location

| Search | Lead(s) | Top hits checked | New location |
|---|---|---|---|
| V01 | X44-0156-01 | AMD/VT-d MSI and IO-APIC IRTE update paths, requestor-ID helpers | none; the AMD IO-APIC path uses one ID for lock, allocation and entry (284-308), and HPET is covered by tracker patch 0001 |
| V02 | X44-0156-02 | allocators, `msi_capability_init`, vPCI MSI (PVH dom0 only) | none |
| V03 | X44-0156-03 | IO-APIC pin helpers | V-017-01, V-017-02 |
| V04, V27 | X44-0157-01, X44-0164-01 | free-list helpers, `p2m_free_ptp` (under the p2m lock) | none beyond the two leads |
| V05 | X44-0157-02 | VT-d RDM walker (RMRR list only), PCI iterate helpers (boot and shutdown) | none |
| V06 | X44-0157-04 | flush helpers, physmap batch | V-017-10 (refuted) |
| V07 | X44-0157-06 | unity unmap (also returns early for dom_io, consistently), VT-d quarantine init (maps RMRRs) | none |
| V08 | X44-0157-07 | VT-d quarantine init | already in EXP-U39-06 |
| V09 | X44-0158-01 | phantom table copy in `amd_iommu_setup_device_table` (pointers only, under boot) | none |
| V10, V25 | X44-0158-02, X44-0165-04 | remove-device hooks of both vendors | none beyond the two leads |
| V11 | X44-0159-01 | domctl and XSM helpers | V-017-04 to V-017-08 |
| V12 | X44-0159-02 | RDM functions | none |
| V13 | X44-0159-07 | MSI mask-bit helpers | the shifts named in X44-0159-07 |
| V14, V22 | X44-0160-01, X44-0164-03 | fault handlers, requestor-ID helpers | V-017-03 |
| V15 to V18 | X44-0160-02 to -06 | pdev list helpers, add and remove paths | none |
| V19 | X44-0162-01 | RDM walkers | none |
| V20, V21 | X44-0163-01 to -03 | IRTE allocators of both vendors, `get_free_pirqs` (counts downwards and returns the start) | V-017-09 (refuted) |
| V23, V24 | X44-0165-01, X44-0165-02 | context map and unmap family | none |
| V26 | X44-0164-02, X44-0165-05 | fault register code | none |
