# Bug-Class Checklist — Chunk X44-0176 (r44)

Scope:
- `xen/arch/x86/bhb-thunk.S:1-105` (2 functions)
- `xen/arch/x86/bitops.c:1-101` (4 functions)
- `xen/arch/x86/delay.c:1-29` (1 function)
- `xen/arch/x86/extable.c:1-220` (9 functions)
- `xen/arch/x86/flushtlb.c:1-333` (9 functions)

## Reachability & `scope.tsv` Check

`scope.tsv` classifies all five files as class `G` with the generic G10 note ("core services every hypercall and exit path uses..."). Checked against `r44` code and Qubes `xen/.config`:
- `bhb-thunk.S`: class `G` is accurate (`clear_bhb_loops` runs on VMX VMExits and PV stubdom/interrupt entries on eIBRS Intel CPUs lacking `BHI_DIS_S`; `clear_bhb_tsx` is opt-in via `spec-ctrl=bhb-seq=tsx`, default `BHB_SHORT`/`BHB_NONE`).
- `bitops.c`: class `G` is accurate (`find_*_bit` macros reach `__find_*_bit` via `cpumask_*`, `domain_page.c`, `vmap.c`, `passthrough/x86/hvm.c`, `hvm/vmx/intr.c`).
- `delay.c`: barely class `G` — almost all callers are boot/shutdown/SMP/dom0/hardware (`smpboot.c`, `shutdown.c`, `io_apic.c`, `ehci-dbgp.c`, `erst.c`, `microcode/core.c`); the only guest-triggerable path is `iommu_read_log()` (`xen/drivers/passthrough/amd/iommu_init.c:334`, fixed `udelay(1)` retry on AMD IOMMU DMA/PPR fault from a driver domain's passthrough device). No caller passes a guest-controlled duration.
- `extable.c`: class `G` is accurate for `ex_addr`, `ex_cont`, `search_one_extable`, and `search_exception_table` (reached on guest-triggered Xen faults in uaccess, MSR accesses, and emulation stubs); however `cmp_ex`, `swap_ex`, `sort_exception_table`, and `sort_exception_tables` are boot-only under Qubes defaults (`CONFIG_LIVEPATCH` is not set), and `stub_selftest` is not compiled (`CONFIG_SELF_TESTS` is not set).
- `flushtlb.c`: class `G` is accurate (reached via context switches, PV `do_mmuext_op`/`do_update_va_mapping`, HVM/PVH HAP/EPT/NPT P2M flushes, VT-d/AMD IOMMU cache sync, and driver-domain `WBINVD`/`WBNOINVD` emulation).

## Per-Class Pass

### (a) Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- `bitops.c:5-101` (`__find_first_bit`, `__find_next_bit`, `__find_first_zero_bit`, `__find_next_zero_bit`): Checked `BITS_TO_LONGS(size)` (`(((bits)+63)/64)` in `xen/include/xen/types.h:27`), `sub %%ebx, %%edi; shl $3, %%edi; add %%edi, %%eax` (32-bit byte delta shifted by 3 wraps at 2^29 bits = 64 MiB bitmap), and partial-word handling (`offset += BITS_PER_LONG - bit; if (offset >= size) return size;`). Verified all x86/common/drivers callers pass small Xen-internal bitmaps (<= 64K bits) and go through `find_next_bit`/`find_next_zero_bit` macros (`asm/bitops.h:338,370`) which guard `o__ >= s__` before calling into `bitops.c`.
- `delay.c:18-29` (`udelay`): Checked `usecs * (cpu_khz / 1000)` and `(e - s) < ticks` unsigned 64-bit subtraction. All callers pass small constant durations (`1` to `1000` us); no guest-controlled duration exists.
- `extable.c:67-87` (`search_one_extable`): Checked `end - 1` (safe because `core.ex < core.ex_end`), `(last - first) / 2 + first` (no overflow), and `diff = ex_addr(mid) - value` (`long` subtraction within a single `virtual_region`, bounded well within +/-2 GiB because `addr` is `int32_t` relative).
- `flushtlb.c:186-259` (`flush_area_local`): Checked `order = (flags - 1) & FLUSH_ORDER_MASK` (`order = 0xff` when `FLUSH_ORDER` omitted -> `do_tlb_flush()` and `sz = 0` -> `wbinvd()`/`wbnoinvd()`), `if (order < (BITS_PER_LONG - PAGE_SHIFT)) sz = 1UL << (order + PAGE_SHIFT)` (no UB shift), and `(sz >> 10) < c->x86_cache_size`. Note that `cache_flush`/`cache_writeback` take `unsigned int size`, while `sz` is `unsigned long`, but `c->x86_cache_size` is in KB and real hardware cache sizes (and `sz >> 10 < c->x86_cache_size`) keep `sz` well under 4 GiB except if `x86_cache_size` remained at its sentinel `-1U` (not reachable on Intel/AMD x86-64 CPUs where `init_intel_cacheinfo` / `display_cacheinfo` populate `x86_cache_size`, and callers passing `FLUSH_CACHE_EVICT|FLUSH_VA_VALID` only pass `order <= 18` i.e. 1 GiB <= `UINT_MAX`).
- `flushtlb.c:268-317` (`cache_flush`, `cache_writeback`): Checked `end = addr + size`, `addr -= (unsigned long)addr & (clflush_size - 1)`, `clflush_size` fallback `?: 16` preventing infinite loop when `x86_clflush_size == 0`, and verified every r44 caller passes a valid mapped Xen VA and bounded size (`PAGE_SIZE`, `sizeof(...)`, `DBC_WORK_RING_BYTES`, or directmap page from `map_pages_to_xen`). Confirmed `CONFIG_HAS_GRANT_CACHE_FLUSH` is not enabled on x86 in r44 (so the r43 `GNTTABOP_cache_flush` unaligned page-overrun path does not exist in r44).
- Leads produced: none.

### (b) Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Audited all 5 files for array indexing with guest-controlled indices:
  - `bhb-thunk.S`: no memory array loads; itself implements BHI mitigation (`clear_bhb_tsx`, `clear_bhb_loops`) with ITS-safe upper-half-cacheline `ret` offsets and `int3` SLS guards.
  - `bitops.c`: scans Xen-internal bitmaps (`addr` / `p`), no guest-controlled index into an array.
  - `delay.c`: no array accesses.
  - `extable.c`: `search_one_extable()` binary-searches Xen's static `__ex_table` by Xen faulting `%rip` or stub return address (`retaddr`), not a guest-controlled array index; `search_exception_table()` checks `regs->rip` and `regs->rsp` (Xen-mode trap frame) before reading `*(unsigned long *)regs->rsp`.
  - `flushtlb.c`: no guest-indexed array lookups.
- Leads produced: none.

### (c) Guest memory read twice (double fetch), unchecked guest handles, `copy_from_guest`/`copy_to_guest`
- None of the 5 files access guest memory directly or use `copy_{from,to}_guest`, `__copy_*`, or `guest_handle_okay`.
- Verified `search_exception_table()` (`extable.c:122`) reads `*(unsigned long *)regs->rsp` once into local `retaddr` (Xen primary stack, not guest memory) and reuses `retaddr` for both extable lookup and `*stub_ra`.
- Verified `bitops.c` `repe; scasq` + `bsf`/`xor` handles concurrent mutation of a Xen bitmap word safely by re-looping to `1:` if `jz 1b` triggers after another CPU clears/sets the word between `scasq` and `bsf`/`xor`.
- Leads produced: none.

### (d) Locking, RCU, races with vCPU/domain teardown, use-after-free
- `extable.c:92,124` (`search_exception_table`): Calls `find_text_region()` (`xen/common/virtual_region.c:79-96`), which takes `rcu_read_lock(&rcu_virtual_region_lock)` and returns a `const struct virtual_region *` (`core` is static and immortal; `CONFIG_LIVEPATCH` is off so no dynamic regions are ever registered or freed).
- `flushtlb.c:41-61` (`pre_flush`): Lock-free `cmpxchg` loop on `tlbflush_clock`; when wrapping to `0`, raises `NEW_TLBFLUSH_CLOCK_PERIOD_SOFTIRQ` (`smp.c:297-309`), and while `tlbflush_clock == 0` all other CPUs skip incrementing and `NEED_FLUSH()` forces flushes until the global shootdown finishes.
- `flushtlb.c:80-105,109-179` (`do_tlb_flush`, `switch_cr3_cr4`): Both bracket the TLB clock update, CR3/CR4/INVPCID operations, and `this_cpu(pgtable_vcpu) = v` inside `local_irq_save(flags)` / `local_irq_restore(flags)`, preventing races with `invalidate_interrupt()` (`FLUSH_VCPU_STATE` / lazy context switch) and remote `NEED_FLUSH()` checks. Checked XSA-494 (`622c9a5ba95d`) ordering of `write_cr3(cr3)` and `this_cpu(pgtable_vcpu) = v` under IRQs off.
- `flushtlb.c:186-259` (`flush_area_local`): Called locally or from `invalidate_interrupt()` under `flush_lock` serialization in `smp.c:284-292`; `hvm_flush_guest_tlbs()` -> `hvm_asid_flush_core()` operates strictly on `this_cpu(hvm_asid_data)` (note: `switch_cr3_cr4` runs with IRQs off, and `invalidate_interrupt` runs with IRQs off, while `flush_area_local` with `FLUSH_HVM_ASID_CORE` from local CPU runs in `flush_area_mask` with IRQs enabled where an incoming `invalidate_interrupt` could race `++data->core_asid_generation`; in practice both only increment the 64-bit generation counter monotonically, and a lost increment from two simultaneous core-flush requests still leaves the new generation strictly greater than every vCPU's prior generation).
- Leads produced: none.

### (e) Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, RCU domain locks, grant map counts)
- None of the 25 functions in chunk X44-0176 acquire or release page, domain, or grant references (`search_exception_table` calls `find_text_region` which balances its internal `rcu_read_lock`/`rcu_read_unlock`; `stub_selftest` calls `map_domain_page`/`unmap_domain_page` balanced per iteration and is not built).
- Leads produced: none.

### (f) Error paths leaving state half-updated
- `bhb-thunk.S`, `bitops.c`, `delay.c`: No error paths or persistent state mutations.
- `extable.c:90-146` (`search_exception_table`): Only overwrites `*(unsigned long *)regs->rsp` and `*stub_ra` after `fixup != 0` is confirmed (lines 128-141); if no fixup is found, returns `0` without modifying the stack or `*stub_ra`.
- `flushtlb.c:109-179` (`switch_cr3_cr4`): No early returns; always restores `local_irq_restore(flags)` and matches `pre_flush()` with `post_flush(t)`.
- `flushtlb.c:186-259` (`flush_area_local`): Clears `FLUSH_CACHE_EVICT | FLUSH_CACHE_WRITEBACK` from returned `flags` only after completing system-wide cache-line flush/writeback (`cache_flush`/`cache_writeback`), leaving `wbinvd()`/`wbnoinvd()` flags set so remote CPUs also execute per-CPU `wbinvd`/`wbnoinvd`.
- Leads produced: none.

### (g) Hypercall continuations and preemption (unbounded work without preemption)
- `bhb-thunk.S`: Fixed small iteration counts (`clear_bhb_loops`: 5x5=25 or 12x7=84 inner iterations; `clear_bhb_tsx`: 1 TSX abort).
- `bitops.c`: Bounded by internal Xen bitmap sizes (typically <= 4096 bits, max 65536 bits in IOMMU/domid tables).
- `delay.c`: `udelay` busy-waits only for small fixed constants (1 us in the only guest-triggerable caller `iommu_read_log`, capped by `IOMMU_LOG_ENTRY_TIMEOUT`).
- `extable.c`: `search_one_extable` is O(log N) binary search over static `__ex_table`.
- `flushtlb.c`: `flush_area_local` bounds `cache_flush`/`cache_writeback` loop length by `((sz >> 10) < c->x86_cache_size)` (falling back to single-instruction `wbinvd()`/`wbnoinvd()` for larger ranges), and `wbinvd`/`wbnoinvd` from guests are gated by `cache_flush_permitted(d)` (only domains with passthrough/IO resources, e.g., driver domains, which already have `WBINVD` access by design).
- Leads produced: none.

### (h) `ASSERT()`-only checks, and `BUG()` / `BUG_ON()` / `domain_crash()` / `panic()` paths reachable by a guest
- `bitops.c:33,83`: `ASSERT(offset <= size)` in `__find_next_bit` and `__find_next_zero_bit`. In release builds (`CONFIG_DEBUG=n`), this is compiled out, so callers were checked: `find_next_bit()` (`asm/bitops.h:343`) and `find_next_zero_bit()` (`asm/bitops.h:375`) both enforce `if ( o__ >= s__ ) r__ = s__;` before invoking `__find_next_bit`/`__find_next_zero_bit`, and no direct external caller exists.
- `flushtlb.c:115,125`: `ASSERT(!(cr4 & X86_CR4_PCIDE) || !(cr4 & X86_CR4_PGE))` in `switch_cr3_cr4`. Verified `pv_make_cr4()` (`xen/arch/x86/pv/domain.c:188-213`) and `mmu_cr4_features` mutually exclude `X86_CR4_PCIDE` and `X86_CR4_PGE` in release builds as well.
- `flushtlb.c:212-217`: Checked whether a guest can trigger an unhandled `#GP` in `invpcid_flush_one()` (`invpcid` type 0 raises `#GP(0)` on a non-canonical address, with no extable fixup). Traced every guest-reachable caller of `flush_tlb_one_local` / `flush_tlb_one_mask`:
  - `MMUEXT_INVLPG_LOCAL` -> `paging_invlpg()` (`mm.c:6582`) checks `is_canonical_address(linear)`.
  - `MMUEXT_INVLPG_MULTI` (`mm.c:3787`) and `MMUEXT_INVLPG_ALL` (`mm.c:3802`) check `__addr_ok(op.arg1.linear_addr)` (`addr < (1UL<<47) || addr >= 0xffff880000000000UL`), which is strictly a subset of canonical 48-bit addresses and rejects all non-canonical values.
  - `__do_update_va_mapping()` (`mm.c:4490,4522`) calls `map_guest_l1e(va, ...)` which checks `__addr_ok(va)` and returns early on error (`rc != 0`, XSA-279 fix `6c8d50288722`) before reaching `flush_tlb_one_mask()`.
- `extable.c`: No `BUG`/`ASSERT`; interacts with `fixup_exception_return()` (`traps.c:1245-1283`) which has CET shadow-stack `BUG_ON`s, verified `search_exception_table` sets `*stub_ra = retaddr` only when faulting inside the emulation stub half (`[stub + STUB_BUF_SIZE/2, stub + STUB_BUF_SIZE)`) with `retaddr` matching an `invoke_stub` extable entry.
- `bhb-thunk.S:24,72,78,85`: `int3` instructions are unreachable straight-line speculation barriers after unconditional `xabort`, `jmp`, and `ret`.
- Leads produced: none.

### (i) Uninitialised data copied to a guest (padding, partial structures)
- None of the 25 functions copy data to a guest.
- Checked `union stub_exception_token token` (`extable.c:134-137`): designated initialiser zero-initialises all 64 bits (including upper bytes past `ec`/`trapnr`) before writing `token.raw` to the Xen stack slot (`regs->rsp`); this stays internal to Xen's emulator.
- Checked `struct { uint64_t pcid:12; uint64_t reserved:52; uint64_t addr; } desc` (`asm/invpcid.h:11-15`): designated initialiser zeroes `reserved` so `invpcid` does not `#GP` on uninitialised reserved bits.
- Leads produced: none.

### (j) 32-bit compat translation; PV vs HVM vs PVH differences; state of other vCPUs
- `CONFIG_PV32` is disabled in Qubes `xen/.config`, so 32-bit PV compat entry/hypercall paths are not active under Qubes defaults (`compat_mmuext_op` is not reachable by any guest).
- PV64 (stubdoms) vs HVM/PVH differences checked:
  - `bhb-thunk.S`: VMX entry (`hvm/vmx/entry.S:65-66`) and PV/INTR/IST entries (`spec_ctrl_asm.h:283-284,328-329,440-441`) invoke the same thunks with compatible register clobbers (`%rax`, `%rcx`, flags). SVM does not use `clear_bhb_*` (AMD uses IBPB/SRSO mitigations).
  - `flushtlb.c`: `switch_cr3_cr4()` handles switching between PV domains (PCIDE=1, PGE=0 under XPTI) and HVM/idle domains (PCIDE=0, PGE=1), flushing all necessary TLBs and calling `hvm_flush_guest_tlbs()`. `flush_area_local()` flushes all 4 PV PCIDs (`PCID_PV_PRIV`, `PCID_PV_USER`, and XPTI variants) when `CR4.PCIDE` is set on the target CPU, even if the CPU is currently running an idle vCPU (lazy context switch). `guest_flush_tlb_flags()` distinguishes Intel EPT (returns `0`, flushed via `ept_tlb_flush` -> `ept_sync_domain_mask`) vs AMD NPT (`FLUSH_HVM_ASID_CORE`) vs shadow paging (`CONFIG_SHADOW_PAGING=n`).
- Other vCPUs / remote pCPUs: `flush_area_mask()` (`smp.c:262-294`) synchronises remote CPUs via `INVALIDATE_TLB_VECTOR` IPIs running `flush_area_local()`, clearing `FLUSH_CACHE_EVICT`/`FLUSH_CACHE_WRITEBACK` only when `cache_flush`/`cache_writeback` handled the range globally across coherent caches.
- Leads produced: none.

### (k) XSM checks (privileged operations reachable by stub domain or driver domain without `xsm_*`)
- None of the 5 files implement hypercalls or require direct `xsm_*` hooks; access control lives in callers:
  - `do_mmuext_op` (`mm.c:3815`): `MMUEXT_FLUSH_CACHE` / `MMUEXT_FLUSH_CACHE_GLOBAL` require `cache_flush_permitted(currd)` (which requires hardware I/O resources / passthrough, i.e., driver domains or dom0, not ordinary AppVMs or non-passthrough PV stubdoms).
  - `pv/emul-priv-op.c:1243`, `hvm/emulate.c:2451`, `vmx.c:3865`, `svm.c:2269`: `WBINVD`/`WBNOINVD` emulation is likewise gated on `cache_flush_permitted(d)`.
  - `do_update_va_mapping` (`mm.c:4485`): calls `xsm_update_va_mapping`.
- Leads produced: none.

### (l) Chunk's own XSA history (regression or incomplete fix check)
- **XSA-154** (`flushtlb.c`, commit `dff593c7b6eb` / cacheability consistency): Checked `FLUSH_VA_VALID` check in `flush_area_local` (`flushtlb.c:238-247`) and `flush_flags()` macro in `mm.c:5460-5467`. `FLUSH_VA_VALID` is only set for `DIRECTMAP_VIRT_START <= virt < HYPERVISOR_VIRT_END` when `_PAGE_PRESENT` is set and `PAGE_CACHE_ATTRS` changed; `flush_area_local` uses `cache_flush` only when `FLUSH_VA_VALID` is set (or no TLB flush) and falls back to `wbinvd()` otherwise.
- **XSA-254** (`extable.c`, commit `7c508612f7a5` / indirect thunks): Checked `stub_selftest` (`extable.c:191`) uses `INDIRECT_CALL` (and is not built anyway).
- **XSA-279** (related to `flushtlb.c` / `mm.c`, commit `6c8d50288722` / INVPCID `#GP` on non-canonical address): Re-checked every caller of `flush_tlb_one_local`, `flush_tlb_one_mask`, and `flush_area_local` with `order == 0`; all guest-controlled `va` inputs pass `is_canonical_address()` or `__addr_ok()` before reaching `invpcid_flush_one()`.
- **XSA-292** (`flushtlb.c`, commit `6e5f22ba437d` / `switch_cr3_cr4` incomplete TLB flush): Verified every row of the `(PGE, PCIDE)` transition table (`flushtlb.c:139-174`) under `local_irq_save`. Specifically: `0->0 | 1->1` executes `invpcid_flush_all_nonglobals()`; `0->x | 1->0` clears `CR4.PCIDE` on line 156 (architectural full flush of all PCIDs); `1->0 | 0->1` clears `CR4.PGE` on line 143 (flushing globals) and enables `CR4.PCIDE`, then runs `invpcid_flush_all_nonglobals()`; `1->1 | 0->0` clears then restores `CR4.PGE` on lines 143 and 156 (flushing globals). Note `X86_CR3_NOFLUSH` is only set at line 151 when turning off `PCIDE` (`old_cr4` has `PCIDE`, `cr4` does not), which guarantees line 156 executes `write_cr4(cr4)` and flushes the TLB.
- **XSA-402** (`flushtlb.c`, commit `9a67ffee3371` / `cache_flush` vs `cache_writeback` and `sfence` placement): Verified `cache_flush()` (`flushtlb.c:268-296`) places `mfence` before and after the loop for `X86_BUG_CLFLUSH_MFENCE`, and places `sfence` *after* the `clflushopt` loop (`flushtlb.c:293-295`); `cache_writeback()` (`flushtlb.c:298-317`) falls back to `cache_flush()` when `!boot_cpu_has(X86_FEATURE_CLWB)` and places `sfence` after the `clwb` loop (`flushtlb.c:316`).
- **XSA-451** (`extable.c`, commit `91f5f7a91549` / CET shadow stack adjustment on stub exception recovery): Verified `search_exception_table()` (`extable.c:97,140`) clears `*stub_ra = 0` for normal text regions, sets `*stub_ra = retaddr` when recovering from `[stub + STUB_BUF_SIZE/2, stub + STUB_BUF_SIZE)`, and `traps.c:1230-1274` checks `stub_ra` against the shadow stack entry and pops it on both primary and IST shadow stacks.
- **XSA-456** (`bhb-thunk.S`, commit `d5887c0decbd` / BHI clearing sequences): Verified both `clear_bhb_tsx` and `clear_bhb_loops` (short 5x5 and long 12x7). Note that automatic selection of `BHB_LONG` vs `BHB_SHORT` lives outside this chunk in `xen/arch/x86/spec_ctrl.c:1715-1725` (already noted in earlier lane `XEN-CPU-SIDECHAN-EVAL-20261217/ANALYSIS.md`).
- **XSA-469** (`bhb-thunk.S` & `extable.c`, commits `afcb4a06c740` & `2eb1132f7963` / Indirect Target Selection return-thunk & cacheline-half safety): Verified `clear_bhb_tsx` uses `RET` (`jmp __x86_return_thunk` when `CONFIG_RETURN_THUNK=y`, which is enabled via `default INDIRECT_THUNK` in `xen/common/Kconfig:237`), and verified all three raw `ret` instructions in `clear_bhb_loops` (`.Lr1`, `.Lr2`, and `5:`) land in the upper half of 64-byte cachelines (offsets `0x20`, `0x60`, `0x61` relative to the `.balign 64` boundary). Verified `stub_selftest` uses `place_ret()`.
- **XSA-494** (`flushtlb.c`, commit `622c9a5ba95d` / `pgtable_vcpu` tracking): Verified `this_cpu(pgtable_vcpu) = v` is updated right after `write_cr3(cr3)` inside the `local_irq_save`/`local_irq_restore` critical section in `switch_cr3_cr4()` (`flushtlb.c:118-178`).
- Leads produced: none.
