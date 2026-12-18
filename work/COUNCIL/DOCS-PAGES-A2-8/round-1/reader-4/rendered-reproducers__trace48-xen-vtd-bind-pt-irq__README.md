# Trace 48 reproducer: `XEN_DOMCTL_bind_pt_irq` crash on booted Xen `staging` with Intel VT-d

Xen doesn't bounds-check the PCI device and INTx numbers that a device-model stubdomain passes when it binds a passthrough interrupt. On a booted `xen.git` `staging` build (`CONFIG_DEBUG=n`) with Intel VT-d, an unprivileged stubdomain binds device 127 with `XEN_DOMCTL_bind_pt_irq`, and two EOIs from its HVM target then crash Xen in Ring -1. It is a minimal test harness, not an exploit.

It backs advisory [`37-MEDIUM`](../../advisories/02-outside-threat-model-worth-fixing/37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md), [Trace 48](../../traces/48-booted-xen-staging-vtd-bind-pt-irq-ring-minus1-gp.txt) and the patch [`staging-03-passthrough-pt-irq-bounds.diff`](../../patches/verified/xen-upstream-staging/staging-03-passthrough-pt-irq-bounds.diff).

> **Safety notice:** Run it only inside an isolated QEMU `q35` virtual machine that boots a test `xen.gz` build, never on a live `dom0`. QEMU options: `-machine q35,accel=kvm,kernel-irqchip=split -device intel-iommu,intremap=on,caching-mode=on`.

## Result

| Build | What happens |
|---|---|
| Unpatched `staging` | `bind_pt_irq(127, 3)` returns `rc = 0`. The first EOI clears bit 63 of `hvm_irq->dpci` (`0xffff8300... -> 0x7fff8300...`). The second EOI faults in Ring -1: `FATAL TRAP: vec 13, #GP[0000]` in `hvm_dpci_eoi`. |
| With the patch | `bind_pt_irq(127, 3)` returns `rc = -22` (`-EINVAL`). Both EOIs complete and Xen keeps running. |

## Files

| File | What it does |
|---|---|
| `init.c` | `/init` for the PVH `dom0` |
| `guest_dm.c` | Payload of the unprivileged stubdomain `d2` |
| `guest_hvm.c` | Payload of the HVM target `d1` |
| `guest.lds` | Linker script for the flat binaries |

`init.c` creates `d1` as an IOMMU-enabled HVM domain (`CDF_hvm | CDF_hap | CDF_iommu`, with PIC, IOAPIC and LAPIC). It creates `d2` as an unprivileged PVH device-model stubdomain, sets it as the device model of `d1` with `XEN_DOMCTL_set_target(d2 -> d1)`, and grants it GSI 11. It builds minimal 4-level page tables for `d2` and an unrestricted-real-mode entry for `d1`. It unpauses `d2` first, to record the return value of `bind_pt_irq`, and then `d1`.

`guest_dm.c` calls `XEN_DOMCTL_bind_pt_irq(d1, machine_irq=11, PT_IRQ_TYPE_PCI, bus=0, device=127, intx=3)` and `XEN_DMOP_set_pci_link_route(d1, link=2, isa_irq=11)`.

`guest_hvm.c` sends two slave-PIC Specific EOIs (`outb 0x63, 0xa0`) for IRQ 11 (`gsi = 11`).

`guest.lds` places `.text.entry` at offset `0`.

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
