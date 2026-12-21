# Bug-Class Checklist — X44-0041

Chunk: `X44-0041` (`r44`), covering:
- `xen/arch/x86/hvm/mtrr.c:1-820`
- `xen/arch/x86/hvm/nestedhvm.c:1-187`
- `xen/arch/x86/hvm/pmtimer.c:1-390`

---

### a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- `mtrr.c:183-259` (`mtrr_get_type`): checked `mask = -(uint64_t)PAGE_SIZE << order` (EPT callers pass `order` in `{0, 9, 18}`), fixed-range index arithmetic (`0..7`, `8..23`, `24..87` all within `NUM_FIXED_RANGES = 88`), variable-range loop bound `num_var_ranges` (`8` for guests, `<= MTRR_VCNT_MAX = 40` for hardware domain), and `1 << (phys_base & MTRR_PHYSBASE_TYPE_MASK)` (validated by `valid_mtrr_type` to `{0,1,4,5,6}`). Found partial superpage coverage defect at `mtrr.c:233,255`: `phys_mask &= mask` drops mask bits below `PAGE_SHIFT + order`, returning a single variable MTRR's type for the whole superpage instead of `-1` when the range only covers part of the superpage. -> **LEAD X44-0041-01**
- `mtrr.c:442-466` (`mtrr_var_range_msr_set`): checked unsigned underflow on `index = msr - MSR_IA32_MTRR_PHYSBASE(0)` (`(index / 2) >= VCNT` catches wrap), shift width `((uint64_t)1) << phys_addr` (`d->arch.cpuid->extd.maxphysaddr` clamped in `cpu-policy.c:1031-1034` to `<= paddr_bits <= 52`), and `msr_mask` (`0x7ffUL` for mask, `0xf00UL` for base).
- `mtrr.c:547-568` (`hvm_get_mem_pinned_cacheattr`): checked `mask = ~(uint64_t)0 << order` and containment/overlap comparisons (`gfn & mask`, `gfn | ~mask`).
- `mtrr.c:591` (`hvm_set_mem_pinned_cacheattr`): checked `(gfn_start | gfn_end) >> paddr_bits` (uses `paddr_bits` instead of `paddr_bits - PAGE_SHIFT`, allowing GFNs up to `2^paddr_bits - 1`; `hvm_get_mem_pinned_cacheattr` never shifts `range->start`/`range->end`, only compares against `gfn_x(gfn)`). Checked `nr >= 64` cap (`mtrr.c:669`).
- `mtrr.c:710-725` (`hvm_save_mtrr_msr`): checked `VCNT <= ARRAY_SIZE(msr_mtrr_var) / 2` and loop `i * 2`, `i * 2 + 1`; found missing `[i]` subscript at `mtrr.c:723-724` (`m->var_ranges->base`/`mask` instead of `m->var_ranges[i].base`/`mask`). -> **LEAD X44-0041-06**
- `nestedhvm.c:119-151` (`nestedhvm_setup`) and `nestedhvm.c:168-187` (`nestedhvm_vcpu_iomap_get`): checked `nr` (`2` or `3`), `order = get_order_from_pages(nr)`, and `shadow_io_bitmap[i]` (`i` in `0..2`).
- `pmtimer.c:96-101` (`pmt_update_time`) and `pmtimer.c:129-139` (`pmt_timer_callback`): checked `((curr_gtime - s->last_gtime) * s->scale) + s->not_accounted` (monotonic `hvm_get_guest_time` via `vpt.c:41-44`, unsigned wrap safe) and `time_until_flip * pmt_cycles_until_flip` (max `< 5.1e18 < 2^63`, no overflow).
- `pmtimer.c:154-200` (`handle_evt_io`): checked `addr = port - base` and `data >>= 8 * addr` (line 197). Under concurrent relocation via `pmtimer_change_ioport`, `addr` becomes `0x90c0` or `0xffff6f40`, making `8 * addr >= 32` (undefined behavior on `uint32_t` shift). -> **LEAD X44-0041-05**
- `pmtimer.c:307-337` (`pmtimer_change_ioport`): checked 64-bit `version` and `(version ^ old_version) != 1` (handles 64-bit values without 32-bit truncation after commit `4be325e5d4`).

### b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Compared against Xen's own HVM usage in `xen/arch/x86/hvm/hvm.c:3595,3602,3612` (`hvm_msr_read_intercept`, added in commit `f178a00c30`), `vmsi.c`, `hpet.c`, `vioapic.c`, `dm.c`, `vlapic.c`.
- `mtrr.c:417,426` (`mtrr_fix_range_msr_set`) and `mtrr.c:443,449,468` (`mtrr_var_range_msr_set`): guest-controlled `msr` in `hvm_msr_write_intercept` (`hvm.c:3728,3736,3744-3748`) passes `row` and `msr` into `fixed_range_base[row]` and `var_range_base[index]` without `array_index_nospec()`, unlike the RDMSR counterpart in `hvm.c:3595,3602,3612` for the exact same arrays. In `mtrr_var_range_msr_set`, `index` ranges `0..79` across the `case` block while `m->var_ranges` holds 16 `uint64_t` elements (128 bytes), allowing a speculative OOB read up to 512 bytes past `m->var_ranges` at line 449 immediately branched on against guest-supplied `msr_content`. -> **LEAD X44-0041-02**
- `mtrr.c:190-222` (`mtrr_get_type`): guest-controlled GPA `pa` (on EPT fault/misconfig for domains with `is_iommu_enabled(d) || cache_flush_permitted(d)`) is guarded by `if ( (pa < 0x100000) && m->fixed_enabled )` without `array_index_nospec()` / `evaluate_nospec()`. Under speculative misprediction with `pa >= 0x100000`, execution enters the `else` branch (`mtrr.c:213-222`) and indexes `m->fixed_ranges[index*8 + seg]` (`((addr - 0xc0000) >> 12) + 24`, up to ~1 MB past the 88-byte array inside `struct vcpu`), returning the loaded byte to `epte_get_entry_emt` (`p2m-ept.c:572-586`). -> **LEAD X44-0041-03**
- `nestedhvm.c:175-186` (`nestedhvm_vcpu_iomap_get`): index `i` is selected via boolean branches to constants `0..2`, and function is unreachable under Qubes defaults (`nestedhvm_enabled(d)` off).
- `pmtimer.c`: no guest-indexed arrays.

### c. Guest memory double fetch and guest handle helpers (`copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`)
- Checked all three files with `grep` for `copy_from_guest`, `copy_to_guest`, `guest_handle`, `hvm_copy_*`, `hvm_map_*`, `hvm_unmap_*`.
- None of `mtrr.c`, `nestedhvm.c`, or `pmtimer.c` dereferences guest handles or calls `copy_{from,to}_guest`.
- Only `nestedhvm.c:36` (`nestedhvm_vcpu_reset`) calls `hvm_unmap_guest_frame(nv->nv_vvmcx, 1)` (unmap-only, unreachable under Qubes defaults).
- `mtrr.c:733,751` and `pmtimer.c:268,286` use `hvm_save_entry`/`hvm_load_entry` on Xen's internal `hvm_domain_context_t` buffer (`dom0`-only `domctl`).
- Leads produced: none.

### d. Locking, lock order, dropped locks, RCU, teardown races, and use-after-free
- `mtrr.c:168-171` (`hvm_vcpu_cacheattr_destroy`): `xfree(var_ranges)` runs only on `hvm_vcpu_initialise` rollback (before `d->vcpu[id]` publication in `domain.c:511`) or RCU `complete_domain_destroy` after domain refcnt reaches zero; no double-free or teardown UAF.
- `mtrr.c:179-272` (`mtrr_get_type`) vs `mtrr.c:380-476` (`mtrr_*_msr_set`): lockless reads of `d->vcpu[0]->arch.hvm.mtrr` when `epte_get_entry_emt` is invoked from another domain (`current->domain != d`) while `vcpu[0]` executes MTRR WRMSRs. `mtrr_cap`/`var_ranges` pointer and allocation size are immutable after init, and each `var_ranges[seg]` qword write is 64-bit aligned with pre-validated memory type bytes; transient cross-field base/mask skew affects only that domain's own virtual MTRR calculation.
- `mtrr.c:528-696` (`pinned_cacheattr_ranges`): `domain_lock(d)` serializes all list additions/updates/deletions (`mtrr.c:598,647`), `list_del_rcu` + `call_rcu(..., free_pinned_cacheattr_entry)` protects RCU readers in `hvm_get_mem_pinned_cacheattr` (`mtrr.c:552-570`), and `hvm_destroy_cacheattr_region_list` runs only after refcnt drops to zero (already-deleted nodes are off-list and self-freed).
- `nestedhvm.c:69-72` (`nestedhvm_vcpu_destroy`): called unconditionally from `hvm_vcpu_destroy` (`hvm.c:1698`); verified `nvmx_vcpu_destroy` (`vvmx.c:166`) and `nsvm_vcpu_destroy` (`nestedsvm.c:96-110`) handle uninitialized nested state safely.
- `pmtimer.c:145-206` (`handle_evt_io`) & `pmtimer.c:307-337` (`pmtimer_change_ioport`): **missing synchronization** around `HVM_PARAM_ACPI_IOPORTS_LOCATION` and `relocate_portio_handler()` (`hvmop_set_param` holds only RCU domain lock; `pmtimer_change_ioport` holds no lock; `handle_evt_io` computes `addr` before `s->lock`). Concurrent guest vCPUs calling `HVMOP_set_param` and PM1a I/O ports can permanently split `TMR_VAL`/`PM1a_STS` across V0/V1 and trigger out-of-range `addr` shift UB at `pmtimer.c:197`. -> **LEAD X44-0041-05**
- `pmtimer.c:210-241` (`handle_pmt_io`), `pmtimer.c:47-142` (`pmt_*`): checked lock hierarchy (`s->lock` -> `pl_time_lock`, `s->lock` -> `hvm_isa_irq_*`, `s->lock` -> `set_timer`; `pmtimer_deinit` calls `kill_timer` without `s->lock`, avoiding ABBA deadlock; Xen spinlocks are non-preemptible against timer softirqs).
- `pmtimer.c:248` (`acpi_save`): reads `msb = acpi->tmr_val & TMR_VAL_MSB` before `spin_lock(&s->lock)` (`dom0`-only save path).
- `pmtimer.c:363-371` (`pmtimer_deinit`): idempotent via `kill_timer(&s->timer)` (`timer.c:419-442`); minor C strict-UB address formation `&d->arch.hvm.pl_time->vpmt` before `!d->arch.hvm.pl_time` check at line 367 (short-circuits before dereference).
- `pmtimer.c:373-380` (`pmtimer_reset`): writes `d->arch.hvm.acpi.tmr_val = 0` without `s->lock` while `pmt_timer_callback` can run concurrently during `hvm_s3_suspend` (affects only target domain's own counter).

### e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, RCU locks, grant map counts)
- `mtrr.c:552-570` (`hvm_get_mem_pinned_cacheattr`): `rcu_read_lock(&pinned_cacheattr_rcu_lock)` is always paired with `rcu_read_unlock` on all exit paths (no early `return` inside critical section).
- `nestedhvm.c:36-37` (`nestedhvm_vcpu_reset`): `hvm_unmap_guest_frame(nv->nv_vvmcx, 1)` immediately clears `nv->nv_vvmcx = NULL` so it cannot double-unmap/double-put (and function is unreachable under Qubes defaults).
- `pmtimer.c`: no page, domain, or grant reference-count manipulations.
- Leads produced: none.

### f. Error paths leaving state half-updated
- `mtrr.c:667-695` (`hvm_set_mem_pinned_cacheattr`): on `-EBUSY`, `-ENOSPC`, or `-ENOMEM`, `newr` is properly freed (`xfree(newr)`) and the list is unmodified, though execution falls through to `finish:` and runs `memory_type_changed(d)` / `p2m_memory_type_changed(d)` unnecessarily (introduced in commit `ab2d47eb13`).
- `mtrr.c:764-781` (`hvm_load_mtrr_msr`): ignores return values of `hvm_set_guest_pat`, `mtrr_fix_range_msr_set`, `mtrr_var_range_msr_set`, `mtrr_def_type_msr_set` (`dom0`-only restore path).
- `mtrr.c:789-810` (`memory_type_changed`): commit `2d779cabdd` dropped `is_iommu_enabled(d) ||` from the top-level `if`, leaving EPT EMT un-invalidated whenever `is_iommu_enabled(d) && !cache_flush_permitted(d)` (including after `hvm_set_mem_pinned_cacheattr` installs a `UC`/`WC`/`UCM` entry) and making `iomem_deny_access()` / `ioports_deny_access()` calls no-ops. -> **LEAD X44-0041-04**
- `nestedhvm.c:135-148` (`nestedhvm_setup`): OOM loop unwinds all prior `alloc_xenheap_pages` allocations and resets `shadow_io_bitmap[i] = NULL`.
- `pmtimer.c:323-336` (`pmtimer_change_ioport`): ignores boolean return values of both `relocate_portio_handler()` calls, allowing partial relocation (one port moved, the other left at the old base) to return `0` and update `params[HVM_PARAM_ACPI_IOPORTS_LOCATION]`. -> **LEAD X44-0041-05**

### g. Hypercall continuations, preemption, and unbounded work
- `mtrr.c:649-670` (`hvm_set_mem_pinned_cacheattr`) and `mtrr.c:553-569` (`hvm_get_mem_pinned_cacheattr`): list length bounded to 64 entries (`nr >= 64` -> `-ENOSPC`).
- `mtrr.c:226` (`mtrr_get_type`): bounded by `num_var_ranges` (`8` for guests, `<= 40` for hardware domain).
- `mtrr.c:789-810` (`memory_type_changed`): `ept_memory_type_changed` walks only the 512 top-level EPT entries (`p2m-ept.c:385`); `flush_all(FLUSH_CACHE_EVICT)` is gated on `cache_flush_permitted(d) && (!SELFSNOOP || (is_iommu_enabled(d) && !iommu_snoop))`.
- `pmtimer.c:164` (`handle_evt_io`): byte loop bounded by `bytes <= 4` (`hvm_portio_accept` enforces `size <= 4`).
- `nestedhvm.c`: no loops over guest-controlled counts.
- Leads produced: none.

### h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Grepped all `ASSERT`, `BUG`, `domain_crash`, `panic` across all three files:
  - `mtrr.c:115`: `ASSERT(is_hardware_domain(v->domain))` — non-hardware domains use constant `MTRR_VCNT = 8 <= MTRR_VCNT_MAX = 40`, cannot hit line 113.
  - `mtrr.c:445`: `ASSERT_UNREACHABLE()` — preceded by `(index / 2) >= VCNT` check in `hvm.c:3745` and returns `0` in release builds.
  - `mtrr.c:550`: `ASSERT(is_hvm_domain(d))` — only called from EPT (`p2m-ept.c:563`, HVM/PVH domains only).
  - `mtrr.c:727`: `BUILD_BUG_ON(...)` — compile-time only.
  - `nestedhvm.c:79`: `ASSERT(d != NULL)` — called via `p2m->domain`, unreachable under Qubes defaults.
  - `pmtimer.c:51,93`: `ASSERT(spin_is_locked(&s->lock))` — verified all callers hold `s->lock`.
- No `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` in the chunk.
- Leads produced: none.

### i. Uninitialized data copied to a guest
- `mtrr.c:701-733` (`hvm_save_mtrr_msr`): `struct hvm_hw_mtrr` consists solely of `uint64_t` fields (no padding) and is zero-initialized via designated initializer at line 701.
- `pmtimer.c:196-200` (`handle_evt_io`) and `pmtimer.c:217-238` (`handle_pmt_io`): `*val` is assigned on every path (including invalid width/direction `*val = ~0` per XSA-121).
- `pmtimer.c:268` (`acpi_save`): `struct hvm_hw_pmtimer` (`uint32_t` + `uint16_t` + `uint16_t`, 8 bytes) has no padding bytes and is zero-initialized in `struct domain`.
- `nestedhvm.c`: copies no structures to guests.
- Leads produced: none.

### j. 32-bit compat translation, PV/HVM/PVH differences, and cross-vCPU state
- No 32-bit compat hypercall translation lives in this chunk (`HVMOP_set_param` and `dm_op` copy structures in `hvm.c`/`dm.c`).
- PV vs HVM vs PVH reachability verified against `scope.tsv`:
  - `mtrr.c`: `d->arch.cpuid->basic.mtrr` (`/*S` in `cpufeatureset.h:95`) is enabled by default for both HVM and PVH qubes, so WRMSR handlers (`mtrr_*_msr_set`) are reached by every HVM and PVH qube; EPT MTRR evaluation (`mtrr_get_type`, `hvm_get_mem_pinned_cacheattr`) runs only when `is_iommu_enabled(d) || cache_flush_permitted(d)` (driver domains like `sys-net`/`sys-usb` on Intel EPT); `hvm_set_mem_pinned_cacheattr` is reached by HVM stub domains via `XEN_DMOP_pin_memory_cacheattr`; `pat_type_2_pte_flags` and `mtrr_pat_not_equal` are unreachable (`CONFIG_SHADOW_PAGING=n`), and `page_pat_type`/`effective_mm_type`/`get_pat_flags` are not built.
  - `nestedhvm.c`: `nestedhvm_vcpu_in_guestmode` and `nestedhvm_vcpu_destroy` are reached by every HVM and PVH qube; the remaining 6 functions are unreachable under Qubes defaults (`XEN_DOMCTL_CDF_nested_virt` off, or `__initcall`).
  - `pmtimer.c`: contrary to `scope.tsv`'s generic note ("reached by every HVM or PVH qube"), `has_vpm(d)` checks `X86_EMU_PM`, which `libxl_x86.c:11-16` sets only for HVM domains (not PVH AppVMs). Thus `pmtimer.c` is reachable only by HVM qubes (`sys-net`, `sys-usb`, HVM AppVMs) and their stub domains (`pmtimer_reset` via `HVM_PARAM_ACPI_S_STATE`).
- Cross-vCPU state:
  - Per-vCPU `v->arch.hvm.mtrr` vs domain-wide EPT in `epte_get_entry_emt` (`p2m-ept.c:486,491-492`), and concurrent guest vCPUs calling `pmtimer_change_ioport` vs `handle_evt_io` (**LEAD X44-0041-05**).

### k. XSM checks (stub domains and driver domains)
- `mtrr.c:580` (`hvm_set_mem_pinned_cacheattr`): reached via `dm_op` (`xsm_dm_op(XSM_DM_PRIV, d)` at `dm.c:363`). Stub domains managing an HVM qube pass `XSM_DM_PRIV`; `UC`/`WC`/`UCM` additionally gated on `is_iommu_enabled(d) || cache_flush_permitted(d)` (`mtrr.c:630`).
- `mtrr.c:698,736` (`hvm_save_mtrr_msr`, `hvm_load_mtrr_msr`) and `pmtimer.c:59,72,243,275` (`hvm_acpi_{power,sleep}_button`, `acpi_{save,load}`): all gated by `xsm_domctl` (dom0 only).
- `pmtimer.c:307` (`pmtimer_change_ioport`): `hvm_allow_set_param` (`hvm.c:4137,4147`) explicitly permits `DOMID_SELF` (`HVM_PARAM_ACPI_IOPORTS_LOCATION`), letting any unprivileged HVM qube invoke it concurrently. -> **LEAD X44-0041-05**
- `pmtimer.c:373` (`pmtimer_reset`): `hvm_allow_set_param` (`hvm.c:4137,4177-4181`) requires `xsm_hvm_param(XSM_TARGET, d)` and `d != current->domain`, so a stub domain can invoke it on its target HVM domain.

### l. Chunk's own XSA history
- **XSA-60** (`1c84d0467351`, `mtrr.c`): removed `vmx_set_uc_mode` logic; confirmed no residual `vmx_set_uc_mode` code exists in `mtrr.c` (`mtrr_pat_not_equal` remains shadow-only and unreachable with `CONFIG_SHADOW_PAGING=n`).
- **XSA-154** (`c61a6f74f80e`, `mtrr.c`): enforced consistent UC cacheability for `mmio_ro_ranges` in `epte_get_entry_emt` (later moved to `p2m-ept.c:495-506`, checked before `hvm_get_mem_pinned_cacheattr` and `mtrr_get_type`); checked `mtrr_get_type` for superpage cacheability consistency and found the partial superpage variable-MTRR bug (**LEAD X44-0041-01**).
- **XSA-428** (`d484dcca7972` / CVE-2022-42333 and `ab2d47eb13` / CVE-2022-42334, `mtrr.c`): capped `pinned_cacheattr_ranges` to 64 entries and serialized list mutations under `domain_lock(d)`. Fix is complete for list corruption and unbounded allocation; noted that `ab2d47eb13` also left `finish:` running `memory_type_changed`/`p2m_memory_type_changed` on `-EBUSY`/`-ENOSPC`/`-ENOMEM`, and subsequent commit `2d779cabdd` broke `memory_type_changed(d)` for `is_iommu_enabled(d) && !cache_flush_permitted(d)` (**LEAD X44-0041-04**).
- **XSA-121** (`c9e57594e1ba` / CVE-2015-2044, `pmtimer.c`): initialized `*val = ~0` on invalid-size reads in `handle_pmt_io`. Verified both `handle_pmt_io` (`pmtimer.c:220`) and `handle_evt_io` (`pmtimer.c:200`) always initialize `*val` on all read paths; checked `handle_evt_io` for other bad-port/bad-offset behavior and found the unsynchronized `HVM_PARAM_ACPI_IOPORTS_LOCATION` shift-count UB (**LEAD X44-0041-05**).
- `nestedhvm.c`: no XSAs in `xsa-history.tsv`.
