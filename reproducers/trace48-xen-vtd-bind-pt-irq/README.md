# Trace 48 Reproducer — Booted `xen.git` `staging` (`CONFIG_DEBUG=n`, Intel VT-d) `XEN_DOMCTL_bind_pt_irq` Ring -1 `#GP`

Minimal, non-weaponized QEMU `q35` + Intel VT-d hypervisor test harness supporting [`37-MEDIUM`](../../advisories/02-outside-threat-model-worth-fixing/37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md), [Trace 48](../../traces/48-booted-xen-staging-vtd-bind-pt-irq-ring-minus1-gp.txt), and [`staging-03-passthrough-pt-irq-bounds.diff`](../../patches/verified/xen-upstream-staging/staging-03-passthrough-pt-irq-bounds.diff).

> **Safety notice:** Run only inside an isolated QEMU `q35` virtual machine booting a test `xen.gz` build (`-machine q35,accel=kvm,kernel-irqchip=split -device intel-iommu,intremap=on,caching-mode=on`) — never on a live `dom0`.

## Files

- `init.c` — PVH `dom0` `/init` orchestrator: creates IOMMU-enabled HVM target domain `d1` (`CDF_hvm | CDF_hap | CDF_iommu`, PIC+IOAPIC+LAPIC) and unprivileged PVH device-model stubdomain `d2` (`XEN_DOMCTL_set_target(d2 -> d1)`, GSI 11 granted), builds minimal 4-level page tables for `d2` and unrestricted-real-mode entry for `d1`, unpauses `d2` first to record the `bind_pt_irq` return value, then unpauses `d1`.
- `guest_dm.c` — Unprivileged `d2` payload calling `XEN_DOMCTL_bind_pt_irq(d1, machine_irq=11, PT_IRQ_TYPE_PCI, bus=0, device=127, intx=3)` and `XEN_DMOP_set_pci_link_route(d1, link=2, isa_irq=11)`.
- `guest_hvm.c` — `d1` HVM payload issuing two slave-PIC Specific EOIs (`outb 0x63, 0xa0`) for IRQ 11 (`gsi = 11`).
- `guest.lds` — Flat binary linker script placing `.text.entry` at offset `0`.

## Expected result ([Trace 48](../../traces/48-booted-xen-staging-vtd-bind-pt-irq-ring-minus1-gp.txt))

- **Unpatched `xen.git` `staging` (`CONFIG_DEBUG=n`):** `d2` receives `rc = 0` from `bind_pt_irq(127, 3)`; `d1`'s first EOI clears bit 63 of `hvm_irq->dpci` (`0xffff8300... -> 0x7fff8300...`), and the second EOI faults in Ring -1 (`FATAL TRAP: vec 13, #GP[0000]` in `hvm_dpci_eoi`).
- **Patched (`staging-03-passthrough-pt-irq-bounds.diff`):** `d2` receives `rc = -22` (`-EINVAL`), and `d1` completes both EOIs without hypervisor crash.
