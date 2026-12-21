# Bug-Class Checklist — Chunk X43-0041 (`xen/arch/x86/mm.c:4367-5523`, tree `r43`)

Scope note cross-check: `scope.tsv` classifies `xen/arch/x86/mm.c` as `G` (guest-reachable). That classification holds for this chunk: PV64 stub domains reach `steal_page` (via `XENMEM_exchange` / `GNTTABOP_transfer` on self) and `do_update_va_mapping*` / `__do_update_va_mapping` (on self and HVM target), and HVM/PVH/driver domains reach `arch_memory_op`. One addition to `scope.tsv`'s reachability note: Qubes patch `0301` also makes `subpage_mmio_write_accept`, `mmio_ro_emulated_write`, `subpage_mmio_write_emulate`, `subpage_mmio_map_page`, and `subpage_mmio_find_page` reachable from an HVM driver domain (such as `sys-usb`) via EPT/NPT write faults when Xen is configured with XHCI DbC console sharing (`dbgp=xhci,share=yes`).

## a. Sizes, counts and indices from a guest
- Checked `steal_page` (`mm.c:4386-4470`): `memflags` is caller-supplied by Xen (`memory.c:707`, `grant_table.c:2337`), not guest-controlled; `page->count_info` requires exact `2 | PGC_allocated`, guaranteeing `tot_pages >= 1` before `domain_adjust_tot_pages(d, -1)`.
- Checked `__do_update_va_mapping`, `do_update_va_mapping`, `do_update_va_mapping_otherdomain` (`mm.c:4473-4605`): `va` checked via `__addr_ok(va)` in `map_guest_l1e` (`pv/mm.c:29`); `flags` masked by `UVMF_FLUSHTYPE_MASK` (3); `vcpumask_to_pcpumask` (`mm.c:3411-3451`) bounds vCPU loop by `d->max_vcpus`.
- Checked `_handle_iomem_range` and `handle_iomem_range` (`mm.c:4655-4703`): checks `s > ctxt->s`, `!(s >> (paddr_bits - PAGE_SHIFT))`, and `ctxt->n + 1 >= ctxt->map.nr_entries` (`mm.c:4658-4665`); `handle_iomem_range` iterates `nr_ioapics` (32-bit `mpc_apicaddr`, so `low + 1` cannot wrap and `s` strictly increases). Both are dom0-only (`XSM_PRIV`).
- Checked `get_mfn_from_pfn` (`mm.c:4705-4758`): `cmd_info.nr_pfns` is `unsigned int` bounded to `<= 2048` (`mm.c:4726`), loop variable `int i` stays within `0..2048`, `nr_pfns == 0` returns `ZERO_BLOCK_PTR` handled safely by `copy_*_guest(..., 0)` and `xfree`.
- Checked `arch_memory_op` (`mm.c:4760-4984`): `XENMEM_set_memory_map` caps `unsigned int nr_entries <= E820MAX` (1024, `mm.c:4775`); `XENMEM_memory_map` clamps `min(map.nr_entries, d->arch.nr_e820)` (`mm.c:4830`); `XENMEM_machine_memory_map` checks `nr_entries < e820.nr_map + 1` and `nr_entries <= ctxt.n + (e820.nr_map - i)` (`mm.c:4858,4881`); `XENMEM_set_pod_target` checks `target.target_pages > d->max_pages` (`mm.c:4944`).
- Checked `subpage_mmio_ro_add` / `_add_page` / `_remove_page` (`mm.c:5004-5129`, `__init` boot-only): enforces `IS_ALIGNED(start, 8)` and `IS_ALIGNED(size, 8)` (`mm.c:5071-5073`); `offset_end <= PAGE_SIZE - 1`, so `i / MMIO_RO_SUBPAGE_GRAN <= 511` stays within `ro_elems` (512 bits).
- Checked `subpage_mmio_write_emulate`, `subpage_mmio_write_accept`, `mmio_ro_emulated_write`, `mmcfg_intercept_write` (`mm.c:5156-5286`):
  - `subpage_mmio_write_emulate` (`mm.c:5179-5201`) validates `offset / 8` in `ro_elems` (`offset` is `PAGE_OFFSET(...)`, `0..4095`), but **fails to add `offset` to `addr` in `writeb`/`writew`/`writel`/`writeq`**, always writing to page offset `0..7`.
  - `mmio_ro_emulated_write` (`mm.c:5243-5244`) verifies natural power-of-2 alignment `((bytes | offset) & (bytes - 1))`, `!bytes`, and `offset == mmio_ro_ctxt->cr2`, keeping 1/2/4/8-byte stores inside a single 8-byte granule; it omits an explicit `bytes > MMIO_RO_SUBPAGE_GRAN` check (unlike `mmcfg_intercept_write` at `mm.c:5270` which checks `bytes > 4`), currently mitigated because both `x86_emulate_ops` structures omit `.get_fpu`, `.cmpxchg`, and `.blk`.
- Checked `alloc_xen_pagetable` through `xen_map_to_mfn` (`mm.c:5294-5523`): internal Xen virtual addresses only; `l4/l3/l2/l1_table_offset` mask to `0..511`.
- Leads produced: `X43-0041-03`, `X43-0041-04`.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array/bitmap indexing sites in `mm.c:4367-5523`:
  - `mp_ioapics[i]` (`mm.c:4690`) and `e820.map[i]` (`mm.c:4867,4886`): Xen-internal loop counters (`nr_ioapics`, `e820.nr_map`), dom0-only.
  - `pfns[i]` (`mm.c:4740-4742`): loop counter bounded by `nr_pfns <= 2048` in dom0-only `get_mfn_from_pfn`.
  - `test_bit(offset / MMIO_RO_SUBPAGE_GRAN, entry->ro_elems)` (`mm.c:5170,5219`): `offset` is `PAGE_OFFSET(...)` (`& 0xfff`), so `offset / 8` is bit-masked to `0..511` unconditionally without relying on a speculative bounds branch.
  - `idle_pg_table[l4_table_offset(v)]` (`mm.c:5340`): internal Xen VA, bit-masked to `0..511`.
  - Conditional lock macros `spin_lock_if` (`mm.c:5350,5387,5425`) and `L3T_LOCK` (`mm.c:5452-5458`) carry speculation barriers (`block_lock_speculation()`).
- Leads produced: none.

## c. Guest memory double fetches and unchecked copy handles
- Checked all `copy_from_guest`, `copy_to_guest`, `__copy_*`, and `guest_handle_*` sites (`mm.c:4541,4561,4660,4669,4718,4733,4749,4772,4796,4818,4831-4832,4853,4856,4861-4862,4883,4901,4917,4930,4961,4976`):
  - `vcpumask_to_pcpumask` (`mm.c:3426-3430`, called from `mm.c:4541,4561`) uses `copy_from_guest_offset`.
  - `_handle_iomem_range` (`mm.c:4669`) and `arch_memory_op` (`mm.c:4883`) use `__copy_to_guest_offset` only after `guest_handle_okay(buffer, ctxt.map.nr_entries)` at `mm.c:4862` and index checks at `mm.c:4664,4881`; `__copy_to_guest_offset` (`guest_access.h:138`) scales by `sizeof(*_s)` (`sizeof(e820entry_t)`).
  - `arch_memory_op` (`mm.c:4832,4901,4961`) uses `__copy_to_guest(arg, ..., 1)` only after `copy_from_guest(..., arg, 1)` succeeded on the same `arg` handle and size.
  - `get_mfn_from_pfn` (`mm.c:4718,4733,4749`) and `XENMEM_set_memory_map` (`mm.c:4772,4796`) copy into private `xmalloc_array` buffers (no double fetch).
- Leads produced: none.

## d. Locking, lock ordering, RCU, and teardown races
- Checked `steal_page` (`mm.c:4386-4470`): atomic `cmpxchg` drops refcount to 0 before `cleanup_page_mappings`; `nrspin_lock(&d->page_alloc_lock)` protects `page_list_del` and `domain_adjust_tot_pages`, with `put_domain` called after unlock. Note `page->count_info |= PGC_allocated | 1` on `cleanup_page_mappings` failure (`mm.c:4432`) is non-atomic RMW, reachable only for PV domains with `need_iommu_pt_sync` failing `iommu_legacy_unmap` (not Qubes PV stubdoms).
- Checked `__do_update_va_mapping` and `do_update_va_mapping_otherdomain` (`mm.c:4473-4605`): `page_lock`/`page_unlock` and `get_pg_owner`/`put_pg_owner` (RCU) are paired on every path including `-ERESTART`.
- Checked `get_mfn_from_pfn` (`mm.c:4705-4758`, Qubes patch `1200`):
  - `rcu_lock_domain_by_any_id(cmd_info.domid)` (`mm.c:4721`) is not released on early `return -ENOMEM` at `mm.c:4727` (`nr_pfns > 2048`) and `mm.c:4731` (`pfns == NULL`).
  - `get_gfn_query(d, pfn, &t)` (`mm.c:4741`) acquires `gfn_lock` (`p2m_read_lock` at `p2m.c:291`) for every translated domain even when returning `INVALID_MFN`, and `mm.c:4742-4745` jumps to `out:` without calling `put_gfn(d, pfn)` (`mm.c:4746`), permanently leaking the P2M read lock and `mm_lock_level` on the calling CPU.
- Checked `arch_memory_op` (`mm.c:4760-4984`): `rcu_lock_domain_by_any_id` paired with `rcu_unlock_domain` on all paths (`mm.c:4785,4792,4799,4809,4965`); `d->arch.e820_lock` is only used at `mm.c:4803` and `mm.c:4821` (never acquired under `p2m` lock, so `copy_to_guest` under `e820_lock` at `mm.c:4831` has no lock-order inversion and copies <= 20 KiB).
- Checked `subpage_mmio_map_page` (`mm.c:5131-5154`): `subpage_ro_ranges` is `LIST_HEAD_RO_AFTER_INIT`; `subpage_ro_lock` serializes lazy `entry->mapped` publication while `ioremap`/`iounmap` run outside `subpage_ro_lock`.
- Checked `virt_to_xen_l3e`/`l2e`/`l1e` and `xen_map_to_mfn` (`mm.c:5336-5523`): `l3t_lock` -> `map_pgdir_lock` matches the documented lock order (`mm.c:2106-2108`), and all paths unlock cleanly.
- Leads produced: `X43-0041-01`, `X43-0041-02`.

## e. Reference counts
- Checked `steal_page` (`mm.c:4399-4462`): `page_get_owner_and_reference` balanced with `put_page` (`fail_put:`) or consumed by the `2 | PGC_allocated -> 0` cmpxchg; `put_domain(d)` runs when `tot_pages` hits 0.
- Checked `__do_update_va_mapping` (`mm.c:4493-4518`): `get_page_from_mfn` paired with `put_page(gl1pg)` (`mm.c:4500,4507,4514`) and `map_guest_l1e` paired with `unmap_domain_page(pl1e)` (`mm.c:4518`).
- Checked `do_update_va_mapping_otherdomain` (`mm.c:4592-4597`): `get_pg_owner` paired with `put_pg_owner`.
- Checked `get_mfn_from_pfn` (`mm.c:4721-4755`): leaks RCU domain reference on `nr_pfns > 2048` and `xmalloc_array` failure (`mm.c:4727,4731`) and leaks P2M GFN lock on `INVALID_MFN` (`mm.c:4742-4745`).
- Checked `arch_memory_op` (`mm.c:4778-4965`): all `rcu_lock_domain_by_any_id` calls matched with `rcu_unlock_domain`.
- Checked `alloc_mapped_pagetable`, `virt_to_xen_l3e`/`l2e`/`l1e`, `xen_map_to_mfn` (`mm.c:5314-5523`): pagetable allocations and `map_domain_page` mappings are freed/unmapped on every normal, race, and OOM path.
- Leads produced: `X43-0041-01`, `X43-0041-02`.

## f. Error paths leaving state half-updated
- Checked `steal_page` (`mm.c:4426-4434`): restores `PGC_allocated | 1` when `cleanup_page_mappings` fails, leaving page intact on `d->page_list`.
- Checked `__do_update_va_mapping` (`mm.c:4525-4569`): returns before TLB flush on `mod_l1_entry` error; on `vcpumask_to_pcpumask` `-EFAULT`, `mask` is cleared (`mm.c:3431`) and `-EFAULT` returned.
- Checked `get_mfn_from_pfn` (`mm.c:4726-4752`): error paths at `mm.c:4727,4731` leave `rcu_lock_domain(d)` held, and error path at `mm.c:4742-4745` leaves P2M read lock held.
- Checked `subpage_mmio_ro_add` (`mm.c:5090-5128`, `__init`): rollback labels undo `subpage_mmio_ro_add_page` calls in reverse order.
- Checked `subpage_mmio_write_emulate` (`mm.c:5156-5207`): does not corrupt internal state on error paths, but normal non-zero offset writes corrupt offset 0 of the MMIO page.
- Leads produced: `X43-0041-01`, `X43-0041-02`, `X43-0041-03`.

## g. Hypercall continuations and preemption
- Checked `do_update_va_mapping` (`mm.c:4579-4581`): continuation format `"lll"` matches `(unsigned long, u64, unsigned long)`.
- Checked `do_update_va_mapping_otherdomain` (`mm.c:4597-4602`): releases `pg_owner` before continuation; format `"llli"` matches `(unsigned long, u64, unsigned long, domid_t)`.
- Checked `arch_memory_op` `XENMEM_set_pod_target` (`mm.c:4952-4965`): continuation format `"lh"` matches `(unsigned long cmd, XEN_GUEST_HANDLE_PARAM(void) arg)` and unlocks RCU domain afterwards; `compat_arch_memory_op` (`x86_64/compat/mm.c:83-93`) translates or cancels continuation cleanly.
- Checked boundedness of loops without preemption: `XENMEM_set_memory_map`/`memory_map` (`<= 1024` entries), `get_mfn_from_pfn` (`<= 2048` entries, dom0-only), `handle_iomem_range` (`<= nr_ioapics + 1`, dom0-only), `subpage_mmio_find_page` (boot-only list of XHCI DbC pages).
- Leads produced: none.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()` paths
- Checked `steal_page` (`mm.c:4444`): `BUG_ON(page->u.inuse.type_info & (PGT_count_mask | PGT_locked | PGT_pinned))` — unreachable because exact refcount `2 | PGC_allocated` dropped to 0 precludes any type count, `PGT_partial`, `PGT_pinned`, or `page_lock`.
- Checked `arch_memory_op` (`mm.c:4943`): `ASSERT(rc < 0)` — holds for all non-zero XSM error returns.
- Checked `subpage_mmio_ro_add_page` / `subpage_mmio_ro_add` (`mm.c:5028,5069,5070,5101,5111`): `__init` boot-only.
- Checked `subpage_mmio_write_emulate` (`mm.c:5204`): `ASSERT_UNREACHABLE()` on `len` not in `{1, 2, 4, 8}` — unreachable with current `x86_emulate_ops` (no `.get_fpu`/`.cmpxchg`/`.blk`), and compiled out in Qubes release builds (`!CONFIG_DEBUG`), falling through to `goto write_ignored`.
- Checked `alloc_xen_pagetable` (`mm.c:5300`): `BUG_ON(!hardware_domain && !pg)` — boot-only before dom0 creation.
- Checked `virt_to_xen_l2e` (`mm.c:5398`), `virt_to_xen_l1e` (`mm.c:5436`), `xen_map_to_mfn` (`mm.c:5476`): internal Xen VA invariants only.
- Leads produced: `X43-0041-04`.

## i. Data copied to a guest without full initialization
- Checked `_handle_iomem_range` (`mm.c:4662-4669`): `struct __packed e820entry` has no padding; all three fields initialized.
- Checked `get_mfn_from_pfn` (`mm.c:4739-4749`): every entry `pfns[0..nr_pfns-1]` overwritten before `copy_to_guest`.
- Checked `arch_memory_op`: `XENMEM_memory_map` (`mm.c:4818,4831-4832`), `XENMEM_machine_memory_map` (`mm.c:4853,4883,4901`), `XENMEM_set/get_pod_target` (`mm.c:4930,4959-4961`) copy back structs initially copied from guest (preserving guest's own padding bytes) plus packed `e820entry` arrays; `XENMEM_machphys_mapping` (`mm.c:4909-4917`) uses three `xen_ulong_t` fields with no padding.
- Leads produced: none.

## j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs
- Checked `compat_update_va_mapping` and `compat_update_va_mapping_otherdomain` (`mm.c:4609-4642`): not built (`CONFIG_PV32` disabled in Qubes `xen/.config`).
- Checked `compat_arch_memory_op` (`xen/arch/x86/x86_64/compat/mm.c:12-175`, built via `CONFIG_COMPAT=y` for 32-bit HVM/PVH guests): translates `XENMEM_set_memory_map`, `XENMEM_memory_map`, `XENMEM_machine_memory_map`, `XENMEM_set_pod_target`, `XENMEM_get_pod_target` into `COMPAT_ARG_XLAT_VIRT_BASE`; returns `-ENOSYS` for `XENMEM_get_mfn_from_pfn`.
- Checked PV vs HVM/PVH dispatch: `steal_page` rejects `paging_mode_external(d)`; `do_update_va_mapping*` are PV-only; `XENMEM_machphys_mapping` rejected for HVM in `hvm_memory_op` (`hvm/hypercall.c:28-29`).
- Checked Intel VMX vs AMD SVM behavior in `subpage_mmio_write_accept` (`mm.c:5210-5230`) and `mmio_ro_emulated_write` (`mm.c:5233-5255`): on AMD SVM, `svm_do_nested_pgfault` (`hvm/svm/svm.c:1617`) passes `gla = ~0UL` to `hvm_hap_nested_page_fault`, so `subpage_mmio_write_accept` checks bit `511` (`PAGE_OFFSET(~0UL) / 8`) instead of the faulting GPA offset, and `mmio_ro_emulated_write` fails `offset != mmio_ro_ctxt->cr2` (`~0UL`), returning `X86EMUL_UNHANDLEABLE` and causing `domain_crash(v->domain)` at `svm.c:1659` (breaks guest writes on AMD hosts under `dbgp=xhci,share=yes`, crashing only the faulting guest rather than bypassing R/O protection).
- Checked multi-vCPU concurrency: `e820_lock`, `subpage_ro_lock`, `page_lock`, `map_pgdir_lock`, and `l3t_lock` synchronize concurrent vCPU accesses.
- Leads produced: `X43-0041-05` (AMD SVM guest crash; R/O bypass tracked under `X43-0041-03`).

## k. XSM checks for stub domains and driver domains
- Checked `steal_page`: callers enforce `xsm_memory_exchange(XSM_TARGET, d)` / `xsm_grant_transfer`; PV stubdom can only call on self (`paging_mode_external` blocks HVM target).
- Checked `__do_update_va_mapping` (`mm.c:4488`): `xsm_update_va_mapping(XSM_TARGET, d, pg_owner, val)` permits self and stubdom->target (device model) and denies `DOMID_IO`, `DOMID_XEN`, and unrelated domains.
- Checked `get_mfn_from_pfn` (`mm.c:4715`): gated by `is_hardware_domain(current->domain)` instead of an XSM hook (dom0-only under Qubes defaults).
- Checked `arch_memory_op`: `XENMEM_set_memory_map` uses `xsm_domain_memory_map(XSM_TARGET, d)` (`mm.c:4782`, self and stubdom->target); `XENMEM_machine_memory_map`, `XENMEM_set_pod_target`, `XENMEM_get_pod_target` enforce `XSM_PRIV` (`mm.c:4849,4941,4950`, dom0-only). Note `XENMEM_*_pod_target` checks `!is_hvm_domain(d)` at `mm.c:4937` before XSM, exposing PV-vs-HVM type of an arbitrary domid via `-EINVAL` vs `-EPERM` (consistent with `-ESRCH` domid existence across `memory_op`).
- Checked `subpage_mmio_write_accept` (`mm.c:5210`, called from `hvm.c:2025`): allows non-dom0 HVM driver domains (`sys-usb`) to write non-R/O offsets of a subpage-RO page when `dbgp=xhci,share=yes` is active; broken by `X43-0041-03` and `X43-0041-05`.
- Leads produced: `X43-0041-03`, `X43-0041-05`.

## l. Chunk XSA history
- `xsa-history.tsv` lists `-` for `xen/arch/x86/mm.c`; inspected git history on `xen/arch/x86/mm.c` for XSAs touching this chunk's functions:
  - **XSA-279 (`6c8d502887`)**: `__do_update_va_mapping` skips TLB flush on L1e failure so bad guest `va` cannot reach `INVPCID`/`INVLPG` — verified intact at `mm.c:4525-4526`.
  - **XSA-288 (`fe21b78ef9`)** and **XSA-402 (`c1c9cae3a9`)**: `steal_page` calls `cleanup_page_mappings(page)` after atomic refcount zeroing to unmap PV IOMMU and flush non-coherent mappings — verified intact at `mm.c:4411-4434`.
  - **XSA-345 (`1ce75e99d7`)**: `L3T_LOCK`/`L3T_UNLOCK` serializes `xen_map_to_mfn` (`mm.c:5491-5518`) against superpage coalescing/splitting — verified intact.
  - **XSA-453 (`03cf7ca23e`, `42a572a38e`)**: `spin_lock_if` and `L3T_LOCK` speculation barriers in `virt_to_xen_l{3,2,1}e` (`mm.c:5350,5387,5425`) and `mm.c:5452-5458` — verified intact.
- Leads produced: none from regressions at historical XSA sites (all three leads come from out-of-tree Qubes patches `1200` and `0301`).
