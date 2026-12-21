# Bug-Class Checklist — Chunk X44-0109 (`r44`)

Files reviewed:
- `xen/arch/x86/include/asm/page.h:1-406` (8 inline functions + PTE/address/PAT macros, including Qubes patch `1018-x86-Use-Linux-s-PAT.patch` at lines 325, 327, 329)
- `xen/arch/x86/include/asm/paging.h:1-331` (11 inline functions + paging mode / log-dirty macros)
- `xen/arch/x86/include/asm/shadow.h:1-283` (14 inline functions + `!CONFIG_SHADOW_PAGING` stubs / PV L1TF helpers)

## a. Sizes, counts, and indices from a guest
- Checked `page.h`: `l[1-4]e_from_paddr` (lines 111-130) rely on debug-only `ASSERT((pa & ~(PADDR_MASK & PAGE_MASK)) == 0)` on boot-only/unused callers; `l[1-4]e_get_pfn`, `l[1-4]e_get_paddr`, `l[1-4]e_from_pfn`, `l[1-4]_table_offset`, `pgentry_ptr_to_slot` operate on unsigned `intpte_t`/`unsigned long` with explicit masks (`PADDR_MASK & PAGE_MASK`, `511`); `pte_flags_to_cacheattr` (360-363) and `cacheattr_to_pte_flags` (364-367) strictly mask to 3 bits (`[0..7]`) and `PAGE_CACHE_ATTRS` (`0x98`), keeping `8 * pte_flags_to_cacheattr(l1f)` in `[0..56]` in `mm.c:951`; `perms_strictly_increased` (371-384) masks `uint32_t` flags to `_PAGE_PRESENT|_PAGE_RW|_PAGE_USER|_PAGE_NX_BIT` and checks bitwise non-decrease after inverting `_PAGE_NX_BIT`.
- Checked `paging.h`: `paging_logdirty_levels()` (134-136) evaluates to 4 (`BUILD_BUG_ON` at `mm/paging.c:273`), matching `L1..L4_LOGDIRTY_IDX(pfn)` (162-169) shifts (`0, 15, 24, 33`) and masks (`0x7fff`, `511`); `gfn_valid(d, gfn)` (317-320) shifts `unsigned long gfn_x(gfn)` right by `d->arch.cpuid->extd.maxphysaddr - PAGE_SHIFT`, verified clamped to `[20, 40]` by `cpu-policy.c:1031-1035` (`[32, min(host, 52)] - 12`), rejecting `INVALID_GFN` and boundary `1UL << (maxphysaddr - 12)`.
- Checked `shadow.h`: `is_l1tf_safe_maddr` (174-179) masks 64-bit `pte` with `l1tf_addr_mask` (`spec_ctrl.c:1237`) and performs unsigned comparison against `l1tf_safe_maddr`; `pv_l1tf_check_l[1-4]e` (220-238) pass constant levels 1..4 to `pv_l1tf_check_pte`.
- Leads: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all 33 functions across `page.h`, `paging.h`, and `shadow.h`: none index into an array.
- Checked macros in `page.h:175-191` (`l[1-3]e_from_l[2-4]e`) and `paging.h:163-169` (`L1..L4_LOGDIRTY_IDX`): `lXe_from_lYe` is only called on Xen's own tables (`smpboot.c`, `x86_64/mm.c`, `pv/shim.c`) with masked `l*_table_offset`; `L1..L4_LOGDIRTY_IDX` mask to page-sized bitmaps/tables after `VALID_M2P` check in `mm/paging.c:270`.
- Leads: none.

## c. Guest memory double-fetch, private copy, `copy_*_guest`, `guest_handle_okay`
- Checked all 33 functions: none dereference guest handles or read guest memory directly (`shadow_domctl` at `shadow.h:125-130` ignores `u_domctl` and returns `-EINVAL`).
- Checked PTE read/write macros in `page.h:18-34` (`l[1-4]e_read` uses `read_atomic`, `l[1-4]e_write` uses `write_atomic`) and `safe_write_pte` (`paging.h:294-297`, called only from `p2m-pt.c:141,160` on AMD NPT entries with runtime values or 0 under `p2m_lock`/`paging_lock`, emitting an aligned 64-bit store even though it lacks `write_atomic`).
- Leads: none.

## d. Locking, lock order, RCU, teardown races, use-after-free
- Checked `paging.h` dispatchers (`paging_fault`, `paging_ga_to_gfn_cr3`, `paging_flush_tlb`, `paging_update_cr3`, `paging_update_paging_modes`): `d->arch.paging.{update_paging_modes,flush_tlb}` are set once in `hap_domain_init`/`shadow_domain_init` and never cleared; `v->arch.paging.mode` is initialized in `paging_vcpu_init` and only updated to static const `hap_paging_*_mode` structs under `paging_lock(d)` (`hap.c:793`).
- Checked `shadow.h`: `pv_l1tf_check_pte` under `#else` (`!CONFIG_SHADOW_PAGING`, lines 208-213) calls `domain_crash(d)` which acquires `d->shutdown_lock` internally; `pv_l1tf_domain_init` (242-250) runs at domain init after `init_speculation_mitigations()` (`setup.c:2088`); `pv_l1tf_domain_destroy` (252-257) compiles to an empty no-op under `!CONFIG_SHADOW_PAGING`.
- Leads: none.

## e. Reference counts (`get_page`/`put_page`, domain/RCU refs, grant map counts)
- Checked all 33 functions: none acquire or release page, domain, or grant references directly.
- Checked `shadow_put_top_level` (`shadow.h:120-123`) and callers (`mm.c:3384`, `pv/domain.c:502`): `update_cr3` always returns `pagetable_null()` under `!CONFIG_SHADOW_PAGING`, so no top-level reference is ever deferred or leaked.
- Checked callers of `pv_l1tf_check_l[1-4]e` (`promote_l1..l4_table`, `mod_l1..l4_entry` in `mm.c`): `promote_l1_table` unwinds slots `0..i-1` on `-EINTR`, `promote_l2..l4_table` records `PGT_partial` when `i > 0`, and `mod_l1..l4_entry` returns `-ERESTART` before `UPDATE_ENTRY` and `put_page_from_l*e`.
- Leads: none.

## f. Error paths leaving state half-updated
- Checked `shadow.h:183-218` (`pv_l1tf_check_pte`): under `!CONFIG_SHADOW_PAGING`, the error branch calls `domain_crash(d)` (setting `d->is_shutting_down = 1`, leaving `d->is_dying = 0`, `d->arch.pv.check_l1tf = true`, and `PG_SH_forced = 0`) and returns `true`, which callers treat as a retriable preemption rather than a terminal error.
- Checked all remaining 32 functions: none mutate multi-field state or have partial error paths.
- Leads: `X44-0109-01`.

## g. Hypercall continuations and preemption
- Checked `shadow.h:183-218` (`pv_l1tf_check_pte`) and all 9 call sites (`mm.c:1330,1436,1574,1776,2247,2311,2374,2436`, `pv/ro-page-fault.c:140`) plus their hypercall entry points (`do_mmuext_op` at `mm.c:3580-3585,3945`; `do_mmu_update` at `mm.c:4142-4265`; `XEN_DOMCTL_setvcpucontext` at `common/domctl.c:644-652` -> `arch_set_info_guest` at `domain.c:1519-1560`): returning `true` under `!CONFIG_SHADOW_PAGING` creates an infinite `hypercall_create_continuation` loop with zero progress whenever `current->domain != d`.
- Checked all other functions in `page.h`, `paging.h`, `shadow.h`: none create or drive continuations or unbounded loops.
- Leads: `X44-0109-01`.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked `page.h:113,118,123,128` (`l[1-4]e_from_paddr`): `ASSERT((pa & ~(PADDR_MASK & PAGE_MASK)) == 0)` only in unused (`l1e_from_paddr`) or boot-only (`l2e/l3e/l4e_from_paddr`) functions.
- Checked `shadow.h:102-110` (`!CONFIG_SHADOW_PAGING` macros `shadow_vcpu_teardown`, `shadow_teardown`, `shadow_final_teardown`, `shadow_enable`, `shadow_track_dirty_vram`, `shadow_set_allocation`) and `shadow.h:122` (`shadow_put_top_level`): verified all call sites in `mm/paging.c`, `hvm/dm.c:63-65`, `pv/dom0_build.c:1035`, `mm.c:3384`, `pv/domain.c:502` cannot trigger these assertions in r44 (`!CONFIG_SHADOW_PAGING`).
- Checked `shadow.h:186-187,212` (`pv_l1tf_check_pte`): `ASSERT(is_pv_domain(d))` and `ASSERT(!(pte & _PAGE_PRESENT))` are enforced by all callers (`do_mmuext_op` `mm.c:3498`, `do_mmu_update` `mm.c:4087`, `arch_set_info_guest` `domain.c:1318`, and non-present branches at all 9 call sites); `domain_crash(d)` at line 212 crashes `d` on self-calls and fails to terminate foreign-caller continuations.
- Leads: `X44-0109-01`.

## i. Uninitialized data copied to a guest
- Checked all 33 functions across `page.h`, `paging.h`, and `shadow.h`: none copy data to guest memory or populate guest-visible structures.
- Leads: none.

## j. 32-bit compat translation; PV vs HVM vs PVH; other vCPUs
- Checked `r44/xen/.config`: `CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `# CONFIG_PV32 is not set`, `# CONFIG_SHADOW_PAGING is not set`.
- Checked PV vs HVM/PVH function-pointer tables in `paging.h`: `sh_paging_none` (`mm/shadow/none.c:64-71`) leaves `.p2m_ga_to_gfn` and `d->arch.paging.flush_tlb` NULL; verified `paging_flush_tlb` callers (`hvmop_flush_tlb_all` at `hvm.c:4090`, Viridian at `viridian.c:727,779`) and `paging_ga_to_gfn_cr3` caller (`nsvm_hap_walk_L1_p2m` at `nestedsvm.c:1135`) cannot be reached by PV domains.
- Checked `pv_l1tf_check_pte` cross-vCPU / cross-domain behavior: `domain_crash(d)` pauses all vCPUs of `d` via `domain_shutdown(d, SHUTDOWN_crash)` (`common/domain.c:1408-1415`), stopping `d`'s own vCPUs, but leaves a foreign caller (`current->domain != d`) running in an infinite continuation loop.
- Leads: `X44-0109-01`.

## k. XSM checks
- Checked callers of privileged entry points reaching chunk functions: `XEN_DOMCTL_shadow_op` -> `xsm_domctl(XSM_PRIV, d, op)` (`common/domctl.c:550`, blocking stub/driver domains under dummy XSM); `do_mmu_update` -> `xsm_mmu_update(XSM_TARGET, ...)` (`mm.c:4099`) and `paging_mode_refcounts(pt_owner)` (`mm.c:4087`, preventing a PV stubdom from targeting its HVM target's page tables); `do_mmuext_op` -> `is_pv_domain(pg_owner)` (`mm.c:3498`) and `xsm_mmuext_op(XSM_TARGET, ...)` (`mm.c:3504`); `HVMOP_flush_tlbs` -> `is_hvm_domain(current->domain)` (`hvm.c:4090`).
- Leads: none.

## l. Chunk XSA history re-check
- `page.h`:
  - XSA-154 (`c61a6f74f80e`, `l1e_flip_flags` / MMIO cacheability consistency) and XSA-402 (`1be8707c75bf`, `_PAGE_*` memory type macros): re-checked together with Qubes patch `1018-x86-Use-Linux-s-PAT.patch` (`page.h:325,327,329`, `processor.h:70-77`, `mm.c:951,1010,1026,6618-6690`). `pte_flags_to_cacheattr`, `cacheattr_to_pte_flags`, `_PAGE_*`, and `XEN_MSR_PAT` remain consistent and compile-time checked via `BUILD_BUG_ON`.
  - XSA-173 (`4c5d78a10dc8`, pagewalk) and XSA-182 (`e1bff4c2ea3b`, `_PAGE_AVAIL_HIGH`): verified definitions in `page.h:315` and `mm.c` fastpath/disallow masks.
- `paging.h`:
  - XSA-77/97 (`95e6d8222468`, log-dirty preemption), XSA-168 (`bf05e88ed734`, `paging_invlpg` canonical check, now out-of-line in `mm/paging.c`), XSA-173 (`5dbd60e16a1f`, `gfn_valid` maxphysaddr check), XSA-397 (`4f4db53784d9`, VRAM tracking log-dirty), XSA-427 (`33fb3a661223`, `paging_logdirty_levels()`), XSA-438 (`fb0ff49fe9f7`, `paging_update_cr3` returning `pagetable_t`): all fixes intact in r44.
  - XSA-273 (`b76ec3946bf6`, `PG_SH_forced`): `PG_SH_forced` folds to `0` under `!CONFIG_SHADOW_PAGING` (`paging.h:34`), interacting with `pv_l1tf_check_pte`.
- `shadow.h`:
  - XSA-273 (`06e8b622d3f3`, `pv_l1tf_check_pte` and `is_l1tf_safe_maddr`): re-checking the `!CONFIG_SHADOW_PAGING` crash branch added by XSA-273 uncovered `X44-0109-01` (returns `true` after `domain_crash(d)` instead of aborting foreign callers).
  - XSA-280 (`d68e1070c3e8`, shadow OOS flags) and XSA-409 (`22b20bd98c02`, `shadow_set_allocation`): shadow-only (`CONFIG_SHADOW_PAGING` disabled).
  - XSA-438 (`fb0ff49fe9f7`, `shadow_put_top_level` stub at `shadow.h:120-123`): verified unreachable under `!CONFIG_SHADOW_PAGING`.
- Leads: `X44-0109-01`.
