# Bug-Class Checklist — X44-0114 (`xen/arch/x86/mm.c:4364-5850`)

- **a. Sizes, counts, and indices (overflow, truncation, signedness, off-by-one, missing upper bound)**
  - Checked `arch_memory_op()` (`mm.c:4772` `fmap.map.nr_entries > E820MAX` where `E820MAX == 1024` in `xen/arch/x86/include/asm/e820.h:19`; `mm.c:4827` `min(map.nr_entries, d->arch.nr_e820)`; `mm.c:4855,4878` `ctxt.map.nr_entries` checks in `XENMEM_machine_memory_map`; `mm.c:4941` `target.target_pages > d->max_pages`).
  - Checked `_handle_iomem_range()` (`mm.c:4655,4661` `ctxt->n + 1 >= ctxt->map.nr_entries` and `s >> (paddr_bits - PAGE_SHIFT)`) and `handle_iomem_range()` (`mm.c:4681-4699` loop progression `s = low + 1` and `low == ~0UL` termination).
  - Checked `get_mfn_from_pfn()` (`mm.c:4723` `cmd_info.nr_pfns > 2048`, `xmalloc_array(xen_pfn_t, cmd_info.nr_pfns)` at `mm.c:4726`, `nr_pfns == 0` -> `ZERO_BLOCK_PTR`).
  - Checked `subpage_mmio_ro_add()` / `subpage_mmio_ro_add_page()` / `subpage_mmio_ro_remove_page()` (`mm.c:5026-5031,5048-5051,5065-5126` 8-byte `MMIO_RO_SUBPAGE_GRAN` alignment and `offset / 8` within 512-bit `ro_elems`) and `subpage_mmio_write_emulate()` (`mm.c:5183` `offset / MMIO_RO_SUBPAGE_GRAN`, verified callers in `xen/arch/x86/hvm/mmio.c:84,98` and `xen/arch/x86/pv/ro-page-fault.c:352,360,363` bound `offset = PAGE_OFFSET(addr) < 4096` and naturally aligned power-of-two `len <= 8`).
  - Checked `map_pages_to_xen()` (`mm.c:5553-5556,5577-5585,5651-5654,5680-5687,5732-5735` superpage skip count `i` <= `1u << 18`, `i << PAGE_SHIFT` <= `0x40000000` fitting in `unsigned int`, and `nr_mfns` clamping).
  - Leads produced: none.

- **b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`**
  - Checked `xsm_update_va_mapping()` / `xsm_domain_memory_map()` / `xsm_machine_memory_map()` / `xsm_set_pod_target()` / `xsm_get_pod_target()` via `xsm_default_action()` (`xen/include/xsm/dummy.h:84-99`, uses `evaluate_nospec`).
  - Checked `subpage_mmio_write_emulate()` (`mm.c:5183`): `offset` is masked by `PAGE_OFFSET(addr)` (`& 0xfff`) at callers, so `offset / 8` is register-masked to `0..511` rather than branch-checked.
  - Checked `virt_to_xen_l3e/l2e/l1e()`, `xen_map_to_mfn()`, and `map_pages_to_xen()` (`mm.c:5257-5845`): Xen-internal VAs masked by `l{4,3,2,1}_table_offset(v)` (`& 0x1ff`), with `L3T_LOCK` using `block_lock_speculation()` (`mm.c:5374`).
  - Checked `__do_update_va_mapping()` (`mm.c:4470-4569`) and `arch_memory_op()` (`mm.c:4757-4981`): no direct guest-indexed Xen array accesses inside the chunk.
  - Leads produced: none.

- **c. Guest memory double fetch and `copy_from_guest` / `copy_to_guest` / `__copy_*` / `guest_handle_okay`**
  - Checked `__do_update_va_mapping()` (`mm.c:4538,4558`): `bmap_ptr` passed to `vcpumask_to_pcpumask()` (`mm.c:3426-3428`), which uses checked `copy_from_guest_offset()`.
  - Checked `get_mfn_from_pfn()` (`mm.c:4715,4730,4746`): single fetch into `cmd_info` and `pfns[]` with checked `copy_from_guest()` and `copy_to_guest()`.
  - Checked `arch_memory_op()` (`mm.c:4769,4793,4815,4828-4829,4850,4859,4880,4898,4914,4927,4958`) and `_handle_iomem_range()` (`mm.c:4666`): every `__copy_to_guest` / `__copy_to_guest_offset` is preceded by `copy_from_guest` on the same handle (`arg`) or `guest_handle_okay(buffer, ctxt.map.nr_entries)` (`mm.c:4859`). No double-fetch of guest structures.
  - Leads produced: none.

- **d. Locking, RCU, races with vCPU or domain teardown, and use-after-free**
  - Checked `steal_page()` (`mm.c:4383-4467`) against `relinquish_memory()` (`xen/arch/x86/domain.c:2295-2440`) and `arch_free_heap_page()` (`xen/arch/x86/include/asm/mm.h:646-647`): `steal_page()` drops `page->count_info` to 0 at `mm.c:4413` before acquiring `d->page_alloc_lock` at `mm.c:4439`, then calls `page_list_del(page, &d->page_list)` at `mm.c:4445` without checking `d->arch.relmem_list`.
  - Checked `get_mfn_from_pfn()` (`mm.c:4718-4755`): `rcu_lock_domain_by_any_id()` at `mm.c:4718` is not balanced by `rcu_unlock_domain(d)` on early returns at `mm.c:4724,4728`; `get_gfn_query()` at `mm.c:4738` acquires `p2m_lock` (`gfn_lock`) via `p2m_get_gfn_type_access()` (`xen/arch/x86/mm/p2m.c:306`), which is not released via `put_gfn(d, pfn)` when `INVALID_MFN` jumps to `out:` at `mm.c:4739-4742`.
  - Checked `__do_update_va_mapping()` (`mm.c:4495-4511` `page_lock`/`page_unlock`) and `do_update_va_mapping_otherdomain()` (`mm.c:4589-4594` `get_pg_owner`/`put_pg_owner`).
  - Checked `arch_memory_op()` (`mm.c:4800-4804,4818-4835` `d->arch.e820_lock` across all readers/writers of `d->arch.e820`, including `copy_to_guest` under `e820_lock` and `rcu_unlock_domain` on all paths at `mm.c:4782,4789,4796,4806,4962`).
  - Checked `subpage_mmio_find_page()` (`subpage_ro_ranges` is `LIST_HEAD_RO_AFTER_INIT`), `subpage_mmio_map_page()` (`subpage_ro_lock` double-checked locking, `iounmap` outside lock at `mm.c:5154-5166`).
  - Checked `virt_to_xen_l3e/l2e/l1e()`, `xen_map_to_mfn()`, and `map_pages_to_xen()` (`L3T_LOCK`/`L3T_UNLOCK`, nested `map_pgdir_lock`, TLB flush before `free_xen_pagetable` at `mm.c:5540-5549,5645-5647,5776-5779,5823-5826`).
  - Leads produced: `X44-0114-01`, `X44-0114-02`.

- **e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain*`, `get_gfn`/`put_gfn`)**
  - Checked `steal_page()` (`mm.c:4396-4459`): `page_get_owner_and_reference` paired with `put_page` on failure or atomically dropped via `cmpxchg`; `cleanup_page_mappings` error restores `PGC_allocated | 1`; `put_domain(d)` called outside `page_alloc_lock` if `tot_pages` hits 0.
  - Checked `__do_update_va_mapping()` (`mm.c:4490-4515`) and `do_update_va_mapping_otherdomain()` (`mm.c:4589-4594`): `get_page_from_mfn`/`put_page`, `map_guest_l1e`/`unmap_domain_page`, `get_pg_owner`/`put_pg_owner` balanced on every path.
  - Checked `get_mfn_from_pfn()` (`mm.c:4718-4755`): leaks `rcu_unlock_domain(d)` at `mm.c:4724,4728` and leaks `put_gfn(d, pfn)` at `mm.c:4739-4742`.
  - Checked `arch_memory_op()` (`mm.c:4775-4806,4930-4962`): `rcu_lock_domain_by_any_id` / `rcu_unlock_domain` and `xmalloc`/`xfree` balanced on every path.
  - Checked `subpage_mmio_map_page()` (`mm.c:5152-5160`) and `virt_to_xen_l*e` / `xen_map_to_mfn` / `map_pages_to_xen` (`map_domain_page`/`unmap_domain_page`, `alloc_xen_pagetable`/`free_xen_pagetable`).
  - Leads produced: `X44-0114-02`.

- **f. Error paths leaving state half-updated**
  - Checked `steal_page()` (`mm.c:4423-4431` `cleanup_page_mappings` error unwind and `mm.c:4445` list unlink during teardown).
  - Checked `__do_update_va_mapping()` (`mm.c:4522` skips flush when `mod_l1_entry` fails; `vcpumask_to_pcpumask` fault at `mm.c:4538,4558` clears `scratch_cpumask` and returns `-EFAULT`).
  - Checked `get_mfn_from_pfn()` (`mm.c:4724,4728,4739-4742` leaves locks held on error exit).
  - Checked `subpage_mmio_ro_add()` (`mm.c:5134-5141` unwinds `subpage_end` and `subpage_start` on `rangeset_add_range` failure).
  - Checked `map_pages_to_xen()` (`mm.c:5840-5844` unlocks `current_l3page` and unmaps `pl3e`/`pl2e` on OOM; callers such as `__vmap` at `xen/common/vmap.c:235` call `vunmap`).
  - Leads produced: `X44-0114-01`, `X44-0114-02`.

- **g. Hypercall continuations and preemption**
  - Checked `do_update_va_mapping()` (`mm.c:4576-4578` continuation `"lll"` with `va, val64, flags`) and `do_update_va_mapping_otherdomain()` (`mm.c:4594-4599` `put_pg_owner` before `"llli"` continuation with `va, val64, flags, domid`).
  - Checked `arch_memory_op()` `XENMEM_set_pod_target` (`mm.c:4949-4962` `"lh"` continuation with `cmd, arg`, followed by `rcu_unlock_domain(d)` and compat translation in `xen/arch/x86/x86_64/compat/mm.c:83-92`).
  - Checked loop bounds without preemption: `arch_memory_op` e820 copies bounded by `E820MAX` (1024 entries), `get_mfn_from_pfn` bounded by 2048 PFNs, `subpage_mmio_find_page` walks boot-only `subpage_ro_ranges`, `vcpumask_to_pcpumask` bounded by `d->max_vcpus`.
  - Leads produced: none.

- **h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()` paths**
  - Audited all 13 sites in `mm.c:4364-5850`: `mm.c:4441` (`BUG_ON` in `steal_page`, prevented by exact `2 | PGC_allocated` refcount check), `mm.c:4940` (`ASSERT(rc < 0)`), `mm.c:5030,5071,5072,5084,5114,5124` (`__init` boot-only with runtime checks at `5073,5082`), `mm.c:5217` (`BUG_ON(!hardware_domain && !pg)`, boot-only before dom0), `mm.c:5315,5353` (`BUG_ON(*pl3e/_pl2e & _PAGE_PSE)` guarded by `map_pages_to_xen` under `L3T_LOCK`), `mm.c:5393` (`ASSERT_UNREACHABLE` with runtime fallback returning `INVALID_MFN`), `mm.c:5477` (`ASSERT(!mfn_eq(m_, INVALID_MFN))` guarded by `flags & _PAGE_PRESENT` / `flags == PAGE_HYPERVISOR`).
  - Leads produced: none.

- **i. Uninitialized data copied to a guest (padding, partial structures)**
  - Checked `_handle_iomem_range()` (`mm.c:4659-4666` `struct __packed e820entry`, 20 bytes, all fields assigned, zero padding).
  - Checked `get_mfn_from_pfn()` (`mm.c:4736-4746` every `pfns[i]` element written before `copy_to_guest`).
  - Checked `arch_memory_op()` (`mm.c:4828-4829` `d->arch.e820` packed entries and guest-copied `map`; `mm.c:4880,4898` `e820.map` and guest-copied `ctxt.map`; `mm.c:4906-4914` designated-initialized `struct xen_machphys_mapping` with three `xen_ulong_t` fields and zero padding; `mm.c:4927,4956-4958` guest-copied `target` updated by `p2m_pod_get_mem_target`).
  - Leads produced: none.

- **j. 32-bit compat translation; PV vs HVM vs PVH differences; state of other vCPUs**
  - Checked `compat_update_va_mapping` / `compat_update_va_mapping_otherdomain` (`mm.c:4605-4640`, disabled by `# CONFIG_PV32 is not set`).
  - Checked `compat_arch_memory_op()` (`xen/arch/x86/x86_64/compat/mm.c:12-175`) forwarding 32-bit HVM `memory_op` calls to `arch_memory_op()` (`XENMEM_set_memory_map`, `XENMEM_memory_map`, `XENMEM_machine_memory_map`, `XENMEM_set/get_pod_target`) while blocking `XENMEM_machphys_mapping` (also blocked by `hvm_memory_op`) and returning `-ENOSYS` for `XENMEM_get_mfn_from_pfn`.
  - Checked PV vs HVM/PVH differences: `steal_page` rejects `paging_mode_external(d)`, `do_update_va_mapping*` are PV-only hypercalls, `hvm_memory_op` blocks `XENMEM_machphys_mapping`, `subpage_mmio_*` is reachable from both `hvm/mmio.c` and `pv/ro-page-fault.c`.
  - Checked cross-vCPU state: `d->dirty_cpumask` / `vcpumask_to_pcpumask` in `__do_update_va_mapping`, `d->arch.e820_lock` in `arch_memory_op`, `subpage_ro_lock` in `subpage_mmio_map_page`, `L3T_LOCK` + `map_pgdir_lock` in Xen page table helpers.
  - Leads produced: none.

- **k. XSM checks (stub domain or driver domain reaching privileged operations)**
  - Checked `xsm_update_va_mapping(XSM_TARGET, d, pg_owner, val)` (`mm.c:4485`, blocks `DOMID_IO`/`DOMID_XEN`/other domains; permits PV64 stubdom only on self and its own HVM target).
  - Checked `xsm_domain_memory_map(XSM_TARGET, d)` (`mm.c:4779`, permits self/stubdom target on `d->arch.e820` only).
  - Checked `xsm_machine_memory_map(XSM_PRIV)` (`mm.c:4846`), `xsm_set_pod_target(XSM_PRIV, d)` (`mm.c:4938`), `xsm_get_pod_target(XSM_PRIV, d)` (`mm.c:4947`), and `!is_hardware_domain(current->domain)` (`mm.c:4712` in `get_mfn_from_pfn`): all restrict to dom0 under Qubes defaults (dummy XSM).
  - Leads produced: none.

- **l. Chunk XSA history (same bug class and completeness of past fixes)**
  - Checked `xsa-history.tsv` (lists `-` for `xen/arch/x86/mm.c`) and queried git history of `mm.c:4364-5850` in `/srv/qubes-lab/repos/xen`: found XSA-287 (`3d4868a481` "steal_page: Get rid of bogus struct page states") on `steal_page()`, which moved `d->page_alloc_lock` after dropping `page->count_info` to 0 so `steal_page()` mirrors `free_domheap_page()`, and found `03cf7ca23e` (speculative lock hardening in `map_pages_to_xen`).
  - Re-checked the XSA-287 fix site in `steal_page()` (`mm.c:4408-4451`): `free_domheap_pages()` uses `arch_free_heap_page()` (`page_list_del2` covering `d->arch.relmem_list`), whereas `steal_page()` still uses `page_list_del(page, &d->page_list)`.
  - Checked `subpage_mmio_write_emulate()` (`mm.c:5169-5203`) against the older r43 Qubes patch `0301` issue (`C-01`): in r44 (Xen 4.22.0), the upstreamed implementation and both callers (`hvm/mmio.c:84`, `pv/ro-page-fault.c:352,360`) enforce power-of-two naturally aligned `len <= 8` within a single 8-byte granule.
  - Leads produced: `X44-0114-01`.
