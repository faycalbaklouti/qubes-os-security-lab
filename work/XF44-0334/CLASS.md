# Class Changes for X44-0334

Original chunk class: `BOOT` (18 functions across `acpi.h`, `apic.h`, `bootinfo.h`, `fixmap.h`).
Total class changes: **13** (10 `BOOT -> G`, 3 `BOOT -> D0`). Five functions stay `BOOT` (`disable_acpi`, `acpi_noirq_set`, `acpi_ivrs_init` [not-built], `apic_icr_read` [not-built], `next_boot_module_index`).

## Moved BOOT -> G (10 functions)

1. `xen/arch/x86/include/asm/apic.h:apic_mem_write` (52-57)
   - Path: guest `EVTCHNOP_send` / TLB flush / VMX posted interrupt -> `send_IPI_mask` -> `smp.c:send_IPI_mask_{flat,phys}` / `send_IPI_shortcut` (`smp.c:61,193,203,229,239`) -> `apic_write` (`apic.h:96`) -> `apic_mem_write` (on xAPIC hosts); also guest timers -> `timer_softirq_action` -> `apic.c:reprogram_timer` (`1236`) -> `apic_write` -> `apic_mem_write`, and guest IPI/passthrough IRQ EOI -> `ack_APIC_irq` -> `apic_write` -> `apic_mem_write`.
2. `xen/arch/x86/include/asm/apic.h:apic_mem_read` (59-64)
   - Path: guest-triggered xAPIC IPIs -> `smp.c:send_IPI_*` -> `smp.c:apic_wait_icr_idle` (`46`) -> `apic_read` (`apic.h:104`) -> `apic_mem_read`; also passthrough PCI IRQs/EOI via `apic_isr_read` (`irq.c:2000`) and `apic_tmr_read` (`io_apic.c:1627,1696`) -> `apic_read` -> `apic_mem_read`.
3. `xen/arch/x86/include/asm/apic.h:apic_wrmsr` (70-77)
   - Path: guest `EVTCHNOP_send` / TLB flush / VMX posted interrupt -> `send_IPI_mask` -> `genapic/x2apic.c:send_IPI_mask_x2apic_{phys,cluster}` (`99,135`) and `send_IPI_self_x2apic` (`68`) -> `apic_wrmsr` (default `CONFIG_X2APIC_MIXED=y`); also via `apic_write` (`apic.h:94`) from `ack_APIC_irq` and `reprogram_timer`.
4. `xen/arch/x86/include/asm/apic.h:apic_rdmsr` (79-88)
   - Path: passthrough device interrupts and driver-domain `PHYSDEVOP_eoi` -> `irq.c:do_IRQ` (`2000`, `apic_isr_read`), `io_apic.c:mask_and_ack_level_ioapic_irq` (`1627`) / `end_level_ioapic_irq_new` (`1696`, `apic_tmr_read`), `irq.c:irq_move_cleanup_interrupt` (`863`), and PV64 `int $0x80` -> `entry.S:467` (`check_for_unexpected_msi` when `untrusted_msi`) -> `apic_read` (`apic.h:102`) -> `apic_rdmsr`.
5. `xen/arch/x86/include/asm/apic.h:apic_write` (90-97)
   - Path: guest IPIs (`smp.c:send_IPI_mask_{flat,phys}`, `send_IPI_shortcut`), guest timers (`apic.c:reprogram_timer`), and guest IPI / VMX posted-interrupt / passthrough IRQ EOI (`ack_APIC_irq`).
6. `xen/arch/x86/include/asm/apic.h:apic_read` (99-105)
   - Path: guest xAPIC IPIs (`smp.c:apic_wait_icr_idle`), passthrough device unmapped vectors (`irq.c:do_IRQ` -> `apic_isr_read`), driver-domain level INTx / `PHYSDEVOP_eoi` (`io_apic.c` -> `apic_tmr_read`), PV64 `int $0x80` (`entry.S:467` if `untrusted_msi`), and `irq.c:irq_move_cleanup_interrupt`.
7. `xen/arch/x86/include/asm/apic.h:apic_isr_read` (133-136)
   - Path: unmapped interrupt vector from a passthrough PCI device -> `irq.c:do_IRQ` (`2000`) -> `apic_isr_read`; also PV64 stub domain `int $0x80` -> `x86_64/entry.S:467` -> `apic.c:check_for_unexpected_msi` (`1460`) -> `apic_isr_read(0x80)` when `untrusted_msi` is true.
8. `xen/arch/x86/include/asm/apic.h:apic_tmr_read` (138-141)
   - Path: driver domain (`sys-net`/`sys-usb`) level-triggered passthrough PCI GSI interrupt -> `irq.c:do_IRQ` (`2041`) -> `io_apic.c:mask_and_ack_level_ioapic_irq` (`1627`) -> `apic_tmr_read`, and driver-domain `PHYSDEVOP_eoi` / `pirq_guest_unbind` -> `irq.c:desc_guest_eoi` / `flush_ready_eoi` -> `io_apic.c:end_level_ioapic_irq_new` (`1696`) -> `apic_tmr_read`.
9. `xen/arch/x86/include/asm/apic.h:ack_APIC_irq` (156-160)
   - Path: guest IPIs (`smp.c:{event_check,invalidate,call_function}_interrupt`), HVM VMX posted interrupts (`hvm/vmx/vmx.c:pi_{notification,wakeup}_interrupt`), and passthrough PCI interrupts / driver-domain `PHYSDEVOP_eoi` (`msi.c:ack_maskable_msi_irq`, `irq.c:end_nonmaskable_irq`, `irq.c:do_IRQ`, `io_apic.c`).
10. `xen/arch/x86/include/asm/fixmap.h:virt_to_fix` (92-96)
    - Path: compromised PV64 stub domain (`current->domain->target == d`) -> `HYPERVISOR_physdev_op(PHYSDEVOP_unmap_pirq)` (`physdev.c:363-375`) -> `physdev_unmap_pirq` (`physdev.c:145,161`, allowed by `xsm_unmap_domain_pirq(XSM_DM_PRIV, d)`) -> `irq.c:unmap_domain_pirq` (`2510`) -> `msi.c:msi_free_irq` (`562`) -> `virt_to_fix((unsigned long)entry->mask_base)` (and similarly via `PHYSDEVOP_map_pirq` error paths in `irq.c:map_domain_pirq:2284,2372`).

## Moved BOOT -> D0 (3 functions)

11. `xen/arch/x86/include/asm/apic.h:apic_icr_write` (122-131)
    - Path: post-boot dom0 `XENPF_set_processor_pminfo` (`XSM_PRIV`) -> `acpi/cpu_idle.c:repark_cpu` (`1327`), dom0 `XENPF_microcode_update` / debug key `'N'` -> `nmi.c:self_nmi` (`569`), and dom0 CPU hotplug / S3 resume -> `smpboot.c:wakeup_secondary_cpu` (`455,472,509`). No guest path.
12. `xen/arch/x86/include/asm/apic.h:apic_irr_read` (143-146)
    - Path: post-boot dom0 `XENPF_cpu_offline` / S3 suspend -> `common/cpu.c:cpu_down` -> `_take_cpu_down` -> `smpboot.c:__cpu_disable` (`1314`) -> `irq.c:fixup_irqs` (`2701,2764`) -> `apic_irr_read`. No guest path.
13. `xen/arch/x86/include/asm/apic.h:get_apic_id` (148-152)
    - Path: post-boot dom0 `do_mca` (`XEN_MC_physcpuinfo`, `XSM_PRIV`) -> `cpu/mcheck/mce.c:do_mc_get_cpu_info` (`1010`), dom0 reboot -> `shutdown.c:machine_restart` (`550`), S3/shutdown -> `io_apic.c:disable_IO_APIC` (`1435`), and dom0 microcode/debug key -> `nmi.c:{self_nmi,do_nmi_trigger}` (`566,575`). No guest path.
