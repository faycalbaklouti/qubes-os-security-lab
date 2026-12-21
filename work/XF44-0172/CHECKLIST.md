# Bug-Class Checklist: X44-0172

Chunk: `X44-0172` | Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue) | Class: `G`
Files:
- `xen/include/xen/iommu.h:1-531` (15 functions)
- `xen/include/xen/irq.h:1-212` (2 functions)
- `xen/include/xen/pci.h:1-307` (5 functions)

All 1,050 lines (inline functions, macro-expanded helpers, preprocessor macros, struct/union layouts, and declarations) were checked against each bug class below.

## a. Sizes, counts, and indices from a guest
- Checked `xen/include/xen/iommu.h:32-50` (`_dfn`, `dfn_x`, `dfn_add`, `dfn_eq`, `INVALID_DFN`) and callers in `xen/drivers/passthrough/iommu.c:301-465`, `xen/common/memory.c:1053-1081`, `xen/arch/x86/mm/p2m-ept.c:978-985`, `xen/arch/x86/mm/p2m-pt.c:750-752`, `xen/common/grant_table.c:1295,1579-1581`: `dfn_t` wraps full 64-bit `uint64_t` with no narrowing; `dfn_add` is only invoked from `iommu_map`/`iommu_unmap` with `i < page_count` on physical-address-bounded aligned frames, preventing 64-bit wrap.
- Checked `xen/include/xen/iommu.h:155-160` (`IOMMUF_order(n)`) and all uses (`amd/iommu_map.c:404,410,478`, `vtd/iommu.c:2079,2082,2123,2183`, `iommu.c:338,353,425`): `order` from `mapping_order()` is bounded by x86 `page_sizes` (<= 27 < 64). Noted an out-of-chunk latent interface mismatch between `xen/include/xen/iommu.h:160,182-193,349-351` (`struct iommu_ops::unmap_page` takes `unsigned int order`) and `xen/drivers/passthrough/iommu.c:424-425` (passes `flags | IOMMUF_order(order)` since commit `c519819ff5c6`), where `IOMMUF_preempt` (bit 8) would corrupt `order` in `amd_iommu_unmap_page` and `intel_iommu_unmap_page`; checked all `IOMMUF_preempt` call sites across `r44` and upstream `dev-qubes` and confirmed zero callers pass `IOMMUF_preempt` to `iommu_unmap()`.
- Checked `xen/include/xen/irq.h:109-111,174-186` (`irq_to_desc`, `pirq_info`, `pirq_field`, `pirq_to_evtchn`, `pirq_masked`) and `xen/common/radix-tree.c:193-228`: `irq_to_desc(irq)` receives Xen-internal host IRQ numbers bounded by `nr_irqs`; `pirq_info(d, p)` passes `p` to `radix_tree_lookup()`, where `index > radix_tree_maxindex(height)` (`radix-tree.c:211`) catches negative signed `int` values promoted to `unsigned long` and returns `NULL`.
- Checked `xen/include/xen/pci.h:28-69,112-119,162` (`PCI_SEG`, `PCI_BUS`, `PCI_SLOT`, `PCI_FUNC`, `PCI_DEVFN*`, `PCI_BDF`, `PCI_SBDF*`, `ECAM_REG_OFFSET`, `pci_sbdf_t`, `struct pci_dev` anonymous union, `PT_FAULT_THRESHOLD`): all macro arguments are parenthesized, masked, and evaluated once; `pci_sbdf_t` and `struct pci_dev`'s anonymous union (`devfn`/`bus`/`seg`) have identical little-endian byte offsets on x86_64. Noted that `(((s) & 0xffff) << 16)` in `PCI_SBDF4_`/`PCI_SBDF2_` (`pci.h:35-39`) performs signed left shift into bit 31 if `s >= 0x8000` (C standard UB; `CONFIG_UBSAN` is not set in `r44/xen/.config` and GCC x86_64 codegen assigns directly to `uint32_t .sbdf`).
- Leads produced: none.

## b. Guest-controlled array indices without nospec hardening
- Checked all array indexing and speculative barriers across `xen/include/xen/iommu.h`, `xen/include/xen/irq.h`, and `xen/include/xen/pci.h`, compared against `array_index_nospec` / `block_lock_speculation` / `lock_evaluate_nospec` usages across `r44`.
- `xen/include/xen/iommu.h`: no guest-indexed arrays (`iommu_set_feature`/`iommu_clear_feature` at lines 454-455 only use constant `IOMMU_FEAT_COHERENT_WALK` on Arm).
- `xen/include/xen/irq.h:110,175`: `irq_to_desc(irq)` indexes `irq_desc[irq]` using internal host IRQ numbers (`pirq->arch.irq`, `msi_desc->irq`, `vector_irq[vector]`), not raw guest indices; `pirq_info(d, p)` delegates to `radix_tree_lookup_element()` (`xen/common/radix-tree.c:218`), which masks every slot offset with `& RADIX_TREE_MAP_MASK` (0..63), preventing out-of-bounds speculative indexing.
- `xen/include/xen/pci.h:193-205`: `pcidevs_lock()` calls `block_lock_speculation()` and `pcidevs_trylock()` wraps `pcidevs_trylock_unsafe()` in `lock_evaluate_nospec()`, matching `xen/include/xen/spinlock.h` and `xen/include/xen/rwlock.h` (`CONFIG_SPECULATIVE_HARDEN_LOCK=y`).
- Leads produced: none.

## c. Guest memory double fetch and guest handle checks
- Checked all 22 functions and all macros in `iommu.h`, `irq.h`, and `pci.h`: none read or write guest memory or dereference `XEN_GUEST_HANDLE*`.
- `iommu_do_domctl` inline stub (`iommu.h:472-476`, not built under `CONFIG_HAS_PASSTHROUGH=y`) ignores `u_domctl` and returns `-ENOSYS`.
- Leads produced: none.

## d. Locking, RCU, teardown races, and use-after-free
- Checked `xen/include/xen/iommu.h:98-105,514-519`: `clear_iommu_hap_pt_share()` runs only during single-threaded `__init` boot; `iommu_update_ire_from_msi()` forwards to `iommu_ops.update_ire_from_msi` under caller locks (`desc->lock` / `pcidevs_lock` / `d->pci_lock`, e.g., `xen/arch/x86/hvm/vmx/vmx.c:406-424`).
- Checked `xen/include/xen/irq.h:144-160,165-185`: `get_irq_regs()` and `set_irq_regs()` access per-CPU `this_cpu(irq_regs)` in non-migrating interrupt/exception context (`do_IRQ` at `xen/arch/x86/irq.c:1986,2127` with IRQs disabled, and serial poll exception handlers in `ns16550.c:257,271`, `ehci-dbgp.c:1275,1283`) in strict LIFO pairs. `struct pirq` carries `struct rcu_head rcu_head` (`irq.h:168`), and `pirq_field()` performs a single lookup before reading one field.
- Checked `xen/include/xen/pci.h:183-218`: `pcidevs_lock()` and `pcidevs_trylock()` wrap `_rspin_lock`/`_rspin_trylock` on `_pcidevs_lock` with speculation barriers; grepped the entire `r44` tree and confirmed zero direct callers of `pcidevs_lock_unsafe()` or `pcidevs_trylock_unsafe()`, and zero non-`ASSERT` uses of `pcidevs_locked()`. `ASSERT_PDEV_LIST_IS_READ_LOCKED(d)` (`pci.h:213-218`) matches `xen/include/xen/sched.h:498-508`.
- Leads produced: none.

## e. Reference counts
- Checked all functions and macros in `iommu.h`, `irq.h`, and `pci.h`: none touch `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`/`rcu_unlock_domain`, or grant map counts.
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked all 8 compiled reachable inline functions (`_dfn`, `dfn_x`, `dfn_add`, `dfn_eq`, `iommu_update_ire_from_msi`, `get_irq_regs`, `set_irq_regs`, `pcidevs_lock`) and `clear_iommu_hap_pt_share`: each performs a single expression or single assignment with no multi-step rollback paths.
- Checked `iommu_update_ire_from_msi()` (`iommu.h:508-519`) return-value contract (`<0` error, `0` no HW write needed, `1` propagate `msi_msg`) against all 6 call sites (`xen/arch/x86/msi.c:201-209,556-557`, `xen/arch/x86/hvm/vmx/vmx.c:424-433`, `xen/arch/x86/hpet.c:283-293,359-360,495-506`): every hardware-writing caller explicitly checks `iommu_intremap != iommu_intremap_off` before calling, so the `: 0` fallback cannot silently skip a required non-remapped MSI hardware write.
- Leads produced: none.

## g. Hypercall continuations and preemption
- Checked all functions and macros in `iommu.h`, `irq.h`, and `pci.h`: none contain loops, hypercall continuation logic, or unbounded iterations (`for_each_pdev` at `pci.h:183-184` is a thin `list_for_each_entry` macro whose callers control loop bounds).
- Leads produced: none.

## h. ASSERT()-only checks, BUG(), BUG_ON(), domain_crash(), and panic()
- Checked `xen/include/xen/iommu.h:103` (`ASSERT_UNREACHABLE()` inside `#elif iommu_hap_pt_share` of `clear_iommu_hap_pt_share`): inactive on x86_64 (`iommu_hap_pt_share` is `extern bool`, not a macro) and `__init`-only.
- Checked `xen/include/xen/irq.h:17-18` (`ASSERT_ALLOC_CONTEXT()`) and `xen/include/xen/pci.h:213-218` (`ASSERT_PDEV_LIST_IS_READ_LOCKED(d)`): both are debug-only internal invariant checks compiled out under `NDEBUG` (`# CONFIG_DEBUG is not set`), not guest-input validation guards.
- Confirmed zero `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` calls in all three headers.
- Leads produced: none.

## i. Uninitialized data copied to a guest
- Checked all functions, macros, and struct definitions in `iommu.h`, `irq.h`, and `pci.h`: none copy structures to guest memory or populate public ABI structs.
- Leads produced: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs' state
- Checked `r44/xen/.config`: `CONFIG_PV32` is not set, `CONFIG_COMPAT=y`, `CONFIG_PV=y`, `CONFIG_HVM=y`.
- Checked all three headers for compat translation or cross-vCPU accesses: none exist (`get_irq_regs`/`set_irq_regs` access only `this_cpu(irq_regs)`).
- Checked PV vs HVM/PVH guards: `iommu_use_hap_pt(d)` (`iommu.h:459-460`) checks `IS_ENABLED(CONFIG_HVM) && dom_iommu(d)->hap_pt_share` (PV domains have `hap_pt_share = false`); `arch_pci_clean_pirqs` stub (`pci.h:301-304`) is `#else` of `CONFIG_HVM` (not built).
- Leads produced: none.

## k. XSM checks for stub domains and driver domains
- Checked `r44/xen/.config` (`# CONFIG_XSM is not set`, so `xen/include/xsm/dummy.h` governs).
- Checked all functions in `iommu.h`, `irq.h`, and `pci.h`: none implement hypercall entry points or privileged operations directly; they are typesafe helpers, interrupt register accessors, lock wrappers, and an `iommu_ops` dispatcher whose callers enforce XSM checks (e.g., `physdev_unmap_pirq` at `xen/arch/x86/physdev.c:145`, `map_domain_pirq` at `xen/arch/x86/irq.c:2218`, `pci_restore_msi_state` at `xen/arch/x86/msi.c:1344`).
- Leads produced: none.

## l. Chunk XSA history (`xsa-history.tsv`)
- `xen/include/xen/iommu.h`:
  - `XSA-302` / `XSA-306` (`ba2ab00bbb8c`): `iommu_quarantine` declaration (`iommu.h:57`, `CONFIG_IOMMU_QUARANTINE_BASIC=y`) remains intact.
  - `XSA-321` (`91526b460e50`): `sync_cache` hook replaced by direct `iommu_sync_cache()` / `IOMMU_FEAT_COHERENT_WALK` (`iommu.h:212`).
  - `XSA-400` (`14dd241aad8a`): per-device `quarantine_init(device_t *dev, bool scratch_page)` (`iommu.h:328`) and `iommu_quarantine_dev_init()` (`iommu.h:484`) remain intact.
  - `XSA-450` (`9916fdff4b3e`): `iommu_use_hap_pt(d)` (`iommu.h:459-460`) retains `IS_ENABLED(CONFIG_HVM)`. Checked sibling macro `need_iommu_pt_sync(d)` (`iommu.h:463`), which legitimately applies to both PV and HVM.
- `xen/include/xen/irq.h`: no historical XSAs in `xsa-history.tsv`.
- `xen/include/xen/pci.h`:
  - `XSA-59` (`d061d200eb92`): `pci_find_next_ext_capability()` (`pci.h:274-276`) remains intact.
  - `XSA-302` (`319f9a0ba94c`): `struct pci_dev::quarantine` (`pci.h:133`) remains intact.
  - `XSA-453` (`197ecd838a2a`): `pcidevs_lock()` (`pci.h:194-198`) and `pcidevs_trylock()` (`pci.h:202-205`) are both `static always_inline` with `block_lock_speculation()` / `lock_evaluate_nospec()`. Checked all references in `r44` and confirmed no caller uses `pcidevs_lock_unsafe()` or `pcidevs_trylock_unsafe()` directly.
- Leads produced: none.

## Verification of `scope.tsv` reachability notes
- `xen/include/xen/iommu.h` (class `G`): class `G` matches the code (`_dfn`, `dfn_x`, `dfn_add`, `dfn_eq`, `iommu_update_ire_from_msi` are reached via PCI passthrough IOMMU mappings and MSI/IRTE updates). However, 10 of the 15 functions in this header are not guest-reachable under Qubes x86_64 defaults: `clear_iommu_hap_pt_share` is `__init` boot-only, and 9 inline stubs (`iommu_setup`, `iommu_domain_init`, `iommu_hwdom_init`, `iommu_domain_destroy`, `iommu_assign_dt_device`, `iommu_add_dt_device`, `iommu_release_dt_devices`, `iommu_add_dt_pci_sideband_ids`, `iommu_do_domctl`) are not built (`CONFIG_HAS_PASSTHROUGH=y`, `CONFIG_HAS_DEVICE_TREE_DISCOVERY` unset).
- `xen/include/xen/irq.h` (class `G`): class `G` matches, and reachability is broader than `scope.tsv`'s PCI-passthrough-only description. `set_irq_regs()` and `get_irq_regs()` run in `do_IRQ()` on every host hardware interrupt (including passthrough devices), and the header's `pirq_info`/`pirq_field` macros are also reached by non-passthrough HVM/PVH qubes and stub domains via `PHYSDEVOP_eoi`, `PHYSDEVOP_irq_status_query`, and `EVTCHNOP_bind_pirq`.
- `xen/include/xen/pci.h` (class `G`): class `G` matches (`pcidevs_lock` is reached from stub domains via `PHYSDEVOP_unmap_pirq`, from any guest calling `PHYSDEVOP_restore_msi`/`PHYSDEVOP_restore_msi_ext` before `xsm_resource_setup_pci()` in `pci_restore_msi_state()`, and from passthrough device ATS/PPR error handlers). The other 4 functions (`is_pci_passthrough_enabled`, `arch_pci_device_physdevop`, `pcidevs_trylock`, `arch_pci_clean_pirqs`) are not built under Qubes `r44` config (`CONFIG_HAS_PCI=y`, `CONFIG_HVM=y`, `CONFIG_KEXEC` unset).
