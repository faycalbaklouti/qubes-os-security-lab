# XV-015: similar-code variant search (`VARIANTS.md`)

For all 28 non-refuted leads in `VERIFY.md` (every lead except the 2 refuted items `X44-0138-01` and `X44-0138-06`), I ran `xenidx.py` on `r44` (`-k 12`): 26 unique `similar` runs (one per distinct lead function) and 56 pattern-focused `query` runs (two per lead), recording all 984 hits in `xenidx-runs.tsv` (columns: `kind`, `lead`, `rank`, `score`, `path`, `function`, `start`, `end`, `query`). I inspected the top hits and followed each pattern with full-tree greps across `r44`, checking `r43`, `dev-qubes`, and upstream `staging`.

Four new defect locations outside the already-reported lead sites came out of the search; all four are `code-note` (dom0-only or disabled under Qubes defaults).

## LEAD V-015-01 | xen/arch/x86/msi.c:1168 | pci_prepare_msix() dereferences pdev->msix without a NULL check

VERDICT V-015-01: code-note

- Origin: `X44-0142-04` (`add_msixtbl_entry()` dereferencing `pdev->msix` without checking `!pdev->msix`), surfaced via `->msix->` full-tree grep and `xenidx` `X44-0142-04` search.
- Code: `pci_prepare_msix()` (`xen/arch/x86/msi.c:1156-1180`) looks up `pdev = pci_get_pdev(NULL, ...)` and checks `if ( !pdev )`, then immediately evaluates `else if ( pdev->msix->used_entries != !!off )` at line 1168 without checking `if ( !pdev->msix )` (unlike `__pci_enable_msix()` at `msi.c:1067` and `pdev_msix_assign()` at `drivers/passthrough/msi.c:10`). For any PCI device lacking an MSI-X capability (`pdev->msix == NULL`), line 1168 dereferences NULL in Xen.
- Reach: `PHYSDEVOP_prepare_msix` and `PHYSDEVOP_release_msix` (`xen/arch/x86/physdev.c:513-525`) are gated on `is_hardware_domain(current->domain)` / `XSM_PRIV`, so only dom0 can reach this line.
- Newer code and reports: identical in `r43`, `dev-qubes` (`119f9b8f47`, where commit `00af54ff` only changed the signature to `pci_sbdf_t`), and upstream `staging`. No prior XV verdict or tracker item.

## LEAD V-015-02 | xen/arch/x86/irq.c:2759 | fixup_irqs() unconditionally calls desc->handler->enable(desc) without checking IRQ_DISABLED

VERDICT V-015-02: code-note

- Origin: `X44-0144-04` (`irq_ratelimit_timer_fn()` calling `desc->handler->enable(desc)` on disabled IRQs), surfaced via `->handler->enable` grep across `xen/`.
- Code: `fixup_irqs()` (`xen/arch/x86/irq.c:2728-2761`) skips only `!desc->action || cpumask_subset(desc->arch.cpu_mask, &cpu_online_map)`. If a descriptor has a non-NULL `desc->action` while `desc->status & IRQ_DISABLED` is set (for example via `disable_irq()` or during `__pirq_guest_unbind()`'s `set_eoi_ready` unlock window at `irq.c:1817-1832`), lines 2743-2760 call `disable`, `set_affinity`, and unconditionally `desc->handler->enable(desc)` at line 2760 without checking `!(desc->status & IRQ_DISABLED)`.
- Reach: `fixup_irqs()` runs only on CPU offlining (dom0 / S3 suspend).
- Newer code and reports: identical in `r43`, `dev-qubes`, and upstream `staging`. No prior XV verdict or tracker item.

## LEAD V-015-03 | xen/arch/x86/hvm/hvm.c:4700 | HVMOP_altp2m_vcpu_{enable,disable}_notify index d->vcpu[] without domain_vcpu() or NULL check and read wrong union member on disable

VERDICT V-015-03: code-note

- Origin: `X44-0138-04` (`inject_event()` open-coding `d->vcpu[vcpuid]` without `domain_vcpu()` / `array_index_nospec()`), surfaced via `->vcpu[` grep across `xen/arch/x86/hvm/`.
- Code: in `do_altp2m_op()` (`xen/arch/x86/hvm/hvm.c:4683-4726`), both `HVMOP_altp2m_vcpu_enable_notify` (line 4700) and `HVMOP_altp2m_vcpu_disable_notify` (line 4722) check `vcpu_id >= d->max_vcpus` and then index `v = d->vcpu[...]` directly without `domain_vcpu()` (no `array_index_nospec` clamping and no `v == NULL` check before passing `v` to `altp2m_vcpu_enable_ve()` / `altp2m_vcpu_disable_ve()`, which dereference `v->domain` and `vcpu_altp2m(v)` unconditionally). In addition, line 4722 reads `a.u.enable_notify.vcpu_id` instead of `a.u.disable_notify.vcpu_id` (both sit at offset 0 of the union `a.u`, so it is a latent type/maintenance bug).
- Reach: altp2m is disabled on all domains under Qubes OS defaults (`d->arch.altp2m_active` / `altp2m` opt-in required).
- Newer code and reports: identical in `r43` and `dev-qubes` (`hvm.c:4737`). No prior XV verdict or tracker item.

## LEAD V-015-04 | xen/common/page_alloc.c:1682 | offline_page() via reserve_heap_page() moves free PGC_need_scrub pages off the heap without decrementing node_need_scrub

VERDICT V-015-04: code-note

- Origin: `X44-0135-01` (`free_heap_pages()` + `reserve_offlined_page()` leaking `node_need_scrub[node]`), surfaced via `xenidx` `X44-0135-01` query1 (`reserve_offlined_page`, `offline_page`, `reserve_heap_page`).
- Code: when `offline_page()` (`xen/common/page_alloc.c:1707-1775`) offlines an already-free heap page that still carries `PGC_need_scrub` (awaiting background idle scrubbing), `mark_page_offline()` (`1654-1680`) transitions it from `PGC_state_free` to `PGC_state_offlined` leaving `PGC_need_scrub` intact, and `reserve_heap_page()` (`1682-1705`) -> `reserve_offlined_page()` (`1161-1262`) removes it from the buddy lists onto `page_offlined_list` or `page_broken_list` without decrementing `node_need_scrub[node]` or clearing `PGC_need_scrub`. This causes the same perpetual idle-loop scrubber spin as `X44-0135-01` without needing the page to be freed while offlining.
- Reach: `offline_page()` is reachable only via dom0 `XEN_SYSCTL_page_offline_op` or hardware machine-check memory errors.
- Newer code and reports: identical in `r43` and `dev-qubes`. Direct sibling of `X44-0135-01`.

## Checked and set aside

- **X44-0137-01 (omitted `tlbflush_current_time() == 0` check):** grepped every `tlbflush_current_time` and `tlbflush_timestamp` site across `xen/`. All other callers (`mm.c:3053`, `shadow/common.c:586`, `domain_page.c:106`, `mm.h:621`) go through `NEED_FLUSH()` or `tlbflush_filter()`, both of which explicitly force a flush when `curr_time == 0` (`asm/flushtlb.h:68`). `accumulate_tlbflush()` is the only open-coded timestamp comparison.
- **X44-0137-02 (`MEMF_no_tlbflush` after `init_free_page_fields()`):** the two other callers (`alloc_color_heap_page()` at `page_alloc.c:2099` and `prepare_staticmem_pages()` at `page_alloc.c:3032`) are already recorded as `V-014-01` and `V-014-02` in `XV-014` (`built=no` on Qubes x86).
- **X44-0138-02 (`track_dirty_vram` unlocked `is_dying`):** other dm_op teardown paths (`ioreq_server_*`) are cleaned up idempotently in `hvm_domain_destroy()`, as noted in `XV-013`.
- **X44-0138-03, -09, -10 (`p2m_ioreq_server` / `s->ioreq.va`):** checked `p2m_set_ioreq_server`, `p2m_get_ioreq_server`, `ioreq_server_destroy_all` (domain teardown only), `ioreq_send_buffered` (already checks `if ( !pg )`), `ioreq_server_update_evtchn` (already checks `if ( s->ioreq.va != NULL )`), and `ioreq_server_select` (already checks `if ( !s->enabled )`).
- **X44-0138-04 (`d->vcpu[]` without `domain_vcpu()`):** checked all `->vcpu[` sites in `xen/arch/x86/hvm/` and `xen/common/`. `hvm.c:817, 1035, 1285, 1495`, `mtrr.c:744`, `viridian.c:1156`, `save.c:144`, `domctl.c:610, 795` are dom0 save/restore or domctl paths; `vlapic.c:394, 1619, 1655` and `event_channel.c`/`event_fifo.c` use Xen-internal validated vCPU IDs. The altp2m handlers at `hvm.c:4700, 4722` are recorded above as `V-015-03`.
- **X44-0138-05 (`inject_event` validation):** `pv_inject_event()` is internal Xen exception injection; `vmx_inject_event()` / `svm_inject_event()` vector-14 switch gap is already covered in `proofs/xenproject__xen__hvm-s3-vioapic-dmop-hardening/README.md`.
- **X44-0138-07 (`XEN_DMOP_relocate_memory` 16-bit size truncation / double advance):** checked `xenmem_add_to_physmap()`, `xenmem_add_to_physmap_batch()`, and `compat_dm_op()`; only `XEN_DMOP_relocate_memory` narrows a 32-bit count into 16-bit `xatp.size` and re-adds the chunk after `xenmem_add_to_physmap()` advances `xatp`.
- **X44-0138-08 (`hvm_add_ioreq_gfn` P2M re-insertion):** checked all other callers of `p2m_add_page()` (`xenmem_add_to_physmap_one`, `guest_physmap_add_page`, `hvm_grant_table`); all hold valid page references or operate on newly assigned `PGC_allocated` frames.
- **X44-0138-11 (`0xcfc` PCI config PIO size/alignment):** checked `vpci_portio_read()` / `vpci_portio_write()` (`xen/arch/x86/hvm/io.c:314, 345`), which both enforce `vpci_access_allowed(reg, size)` (clean).
- **X44-0142-01, -02 (`msixtbl` adjacent fixmap offset & RCU/fixmap race):** checked `xen/drivers/vpci/msix.c:adjacent_handle()`, `adjacent_read()`, `adjacent_write()` (`263-476`). vPCI derives table bounds directly from the hardware BAR offset (`VMSIX_ADDR_IN_RANGE`) so guest and physical page offsets cannot diverge, and holds `spin_lock(&vpci->lock)` across `get_table()` and `read_mmio()`/`write_mmio()` (and vPCI is dom0-only on x86).
- **X44-0142-03, -04, -05, -06 (`vmsi.c` `msi_list`, `pdev->msix`, `msixtbl_entry`, `msixtbl_init`):** all other `pdev->msi_list` walkers (`msi.c`) hold `pcidevs_lock` or `d->pci_lock`; all other `->msix->` dereferences check `pdev->msix` except `pci_prepare_msix()` (`V-015-01` above); `hvm_next_io_handler()` runtime callers (`vpci/msix.c:init_msix`, `hvm/io.c:register_vpci_mmcfg_handler`) were already checked in `XV-005` (dom0-only on x86).
- **X44-0144-01 (`move_cleanup_count` across `_clear_irq_vector`):** checked all `move_cleanup_count` / `move_in_progress` sites in `xen/arch/x86/irq.c`; `fixup_irqs()` (`2665-2680`) already handles both `move_cleanup_count` and `move_in_progress`, leaving `_clear_irq_vector()`, `_assign_irq_vector()`, and `irq_move_cleanup_interrupt()` as the only affected sites.
- **X44-0144-02 (`create_irq` unlocked access grant):** `map_domain_pirq()` grants and revokes target domain `d` IRQ access under `write_lock(&d->event_lock)`.
- **X44-0144-03, X44-0145-03 (`destroy_irq` / `unmap_domain_pirq` Multi-MSI force-unbind):** checked all callers of `destroy_irq()` (`ns16550.c`, `amd/iommu_init.c`, `vtd/iommu.c`, `hpet.c`, `msi_free_irq()`, `allocate_and_map_msi_pirq()`) and `vpci_msi_disable()` (`vmsi.c:945-968`, which loops `0..nr-1` calling `pt_irq_destroy_bind()` before `unmap_domain_pirq()`).
- **X44-0144-04 (`handler->enable` without `IRQ_DISABLED` check):** checked every `->handler->enable` site in `xen/`; `move_native_irq()` (`irq.c:818`) explicitly checks `IRQ_DISABLED` first, while `fixup_irqs()` (`irq.c:2759`) omits it (`V-015-02` above).
- **X44-0144-06 (`flush_ready_eoi` with NULL `.end`):** `fixup_eoi()` (`irq.c:2786-2806`) calls `flush_ready_eoi()` itself and shares the exact same defect (no separate location).
- **X44-0145-01 (`__pirq_guest_unbind` stale `action` after lock drop):** checked `desc_guest_eoi()` (`irq.c:1508-1551`) and `pirq_guest_bind()` (`irq.c:1630-1758`); `desc_guest_eoi()` does not touch `action` after `spin_unlock_irq(&desc->lock)`, and `pirq_guest_bind()` re-fetches `guest_action(desc)` on retry.
- **X44-0145-02 (`cleanup_domain_irq_pirq` without `clear_domain_irq_pirq`):** checked all other callers (`pirq_guest_unbind()` at `1862/1878` and `unmap_domain_pirq()` at `2479/2497`); both call `clear_domain_irq_pirq()` before `cleanup_domain_irq_pirq()`.
- **X44-0145-04 (`allocate_pirq` skipping checks when `pirq >= 0`):** `allocate_and_map_gsi_pirq()` and `map_domain_emuirq_pirq()` handle single entries only and check existing mappings; the `allocate_and_map_msi_pirq()` caller side is already tracked as `X44-0146-03` in `XV-016`.
