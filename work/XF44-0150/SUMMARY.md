# Summary — XF44-0150 (Chunk X44-0150: `xen/common/irq.c:1-68`)

## Counts
- **Functions reviewed**: 5 (`xen/common/irq.c:1-68`, tree `r44`, Xen 4.22.0 + qubes-vmm-xen `main` queue)
- **clean**: 2 (`irq_actor_none`, `irq_startup_none`)
- **lead**: 1 (`init_one_irq_desc`)
- **unreachable**: 2 (`no_action`, `disable_irq`)
- **not-built**: 0

`ledger_check.py X44-0150 LEDGER.tsv`: `OK X44-0150 rows=5`.

## Leads by confidence
- **`X44-0150-01`** (`xen/common/irq.c:30`, `init_one_irq_desc`): **`defect: high`**, **`trigger under Qubes defaults: low`** — Prematurely sets `desc->handler = &no_irq_type` (making `irq_desc_initialized(desc)` true) before `spin_lock_init(&desc->lock)`, `cpumask_setall(desc->affinity)`, `INIT_LIST_HEAD(&desc->rl_link)`, and `arch_init_one_irq_desc(desc)` (which heap-allocates `desc->arch.cpu_mask`, `old_cpu_mask`, and `pending_mask` under Qubes' `CONFIG_NR_CPUS=256`), and on `-ENOMEM` frees `desc->affinity` (and `desc->arch.cpu_mask` inside `arch_init_one_irq_desc`) without zeroing pointers before clearing `desc->handler = NULL`. Reachable on fresh dynamic IRQ slots by any HVM qube's PV64 stub domain via `PHYSDEVOP_map_pirq` (`XSM_DM_PRIV`); winning the race requires concurrent runtime `cpu_up()` (`setup_vector_irq()`, causing a hypervisor NULL dereference / UAF read) or debug key `'M'` (`dump_msi()`, corrupting `desc->lock` tickets into a permanent deadlock). Identical in `r43` (Xen 4.19.6) and newest upstream `QubesOS/xen` (`119f9b8f47`).

## Check of `scope.tsv` reachability note
`scope.tsv` assigns `xen/common/irq.c` to class `G` with the generic G08 passthrough note (*"PCI passthrough to sys-net/sys-usb: IOMMU mappings and fault handling for device DMA, pirq and MSI binding from the stub domain, EOI and MSI-X table writes from the qube, interrupts from the device"*).
- **Class `G` is accurate**: `init_one_irq_desc` is reached via stubdom `PHYSDEVOP_map_pirq`, and `irq_actor_none`/`irq_startup_none` are reached via `hw_irq_controller` ops (`pci_msi_nonmaskable`, `no_irq_type`, `ioapic_edge_type`) during passthrough IRQ management and interrupts.
- **Inaccuracies/nuances in the note**:
  1. `init_one_irq_desc` is reachable by **any** HVM qube's PV64 stub domain (not only `sys-net`/`sys-usb` with PCI passthrough) because `allocate_and_map_msi_pirq()` calls `create_irq()` before `map_domain_pirq()` checks `pci_get_pdev(d, msi->sbdf)`.
  2. `no_action` (PIC cascade IRQ 2) and `disable_irq` (Xen hardware `ns16550` serial UART ISR) are not reachable by guests, stub domains, or driver domains.
  3. `xen/common/irq.c` contains no IOMMU mapping/fault handling or MSI-X table write logic.

## Model record (from session transcript)
- **Source review, sequential ledger audit, bug-class checklist, duplicate/variant investigation, and report writing**: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; 100% of assistant messages in session transcript, zero refusal fallbacks).
- **Scope**: Static source review only; no lab tests, no exploit/PoC code, no submitted patches or prose, no proof-for-publish artifacts.
