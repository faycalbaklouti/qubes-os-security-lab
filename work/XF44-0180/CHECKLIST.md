# Bug-Class Checklist — X44-0180 (tree r44)

Chunk files (13 headers, 1,387 lines, 62 functions): `ldt.h`, `muldiv64.h`, `nospec.h`, `pdx.h`, `processor.h`, `prot-key.h`, `psr.h`, `pt-contig-markers.h`, `random.h`, `shared.h`, `shstk.h`, `softirq.h`, `spec_ctrl.h` under `xen/arch/x86/include/asm/`.

## (a) Sizes, counts, and indices from a guest
- `ldt.h:12-18` (`load_LDT`): `v->arch.pv.ldt_ents` checked `!= 0` locally and `<= 8192` at `mm.c:3841`, `domain.c:1233`; `ents * 8 - 1` stays in `[7, 65535]`.
- `muldiv64.h:7-17` (`arch_muldiv64`): checked `divq` zero-divisor and quotient-overflow (`RDX >= c`) conditions across all x86 callers; `emul-i8254.c:64` (`PIT_FREQ < SYSTEM_TIME_HZ`) and `time.c:344,1173` (`actual > target`) always satisfy `0 <= b < c`, while `ticks_to_ns`/`ns_to_ticks` are unused on x86.
- `pt-contig-markers.h:51-101` (`pt_update_contig_markers`): `idx` masked to `0..511` (`< CONTIG_NR`) by `pfn_to_pde_idx`/`address_level_offset`; `level` is `1..4` so `shift + b <= 47 < 64`; marker values `0..9` fit in 4-bit `CONTIG_MASK`.
- `softirq.h:21-57` (`arch_set_softirq`): `nr` is compile-time `< NR_SOFTIRQS` (`11 < 32`), `cpu` comes from Xen `cpumask_t` / `v->processor` / `timer->cpu`.
- `processor.h:399-419` (`get_cpu_family`): bitfield shifts bounded; reads toolstack/host `raw_fms` only.
- Leads: none.

## (b) Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- `nospec.h:10-89`: inspected `barrier_nospec_{true,false}`, `evaluate_nospec`, `block_speculation`, `array_index_mask_nospec`, `arch_block_lock_speculation`, `barrier_lock_{true,false}`, `arch_lock_evaluate_nospec`. `alternative()` carries `asm_inline volatile` + `"memory"` clobber; distinct `#nospec-true`/`#nospec-false` strings prevent branch merging; `array_index_mask_nospec` uses branchless unsigned 64-bit `cmp`/`sbb` handling `size == 0` and negative signed casts.
- No guest-indexed array lookup exists inside the 13 chunk headers (`pt_update_contig_markers` indexes `pt[0..511]` only after caller masks `idx` to 9 bits; `arch_set_softirq` indexes `irq_stat[cpu]` with Xen-owned `cpu`).
- Leads: none.

## (c) Double fetch and guest-memory copy helpers
- No `copy_from_guest`, `copy_to_guest`, `__copy_*`, or guest handle dereferences exist in the chunk.
- `shared.h:10-81` (`arch_get_max_pfn`, `arch_get_nmi_reason`, `arch_get_cr2`, `arch_set_cr2`): single load/store per call against permanently mapped `d->shared_info` or `v->vcpu_info_area.map` (`mm.c:478` reads `arch_get_max_pfn` once; `pv/callback.c:37` reads `arch_get_nmi_reason` once).
- Leads: none.

## (d) Locking, RCU, interrupts, and races
- `processor.h:248-279` (`write_cr4`): called with IRQs enabled from `pv/emul-priv-op.c:845`; lacks `local_irq_save()` around `mov %[val], %%cr4` and `info->cr4 = val`. An interrupting `invalidate_interrupt` -> `do_tlb_flush` (`flushtlb.c:93-96`) between lines 274 and 278 on a `0 -> 1` `FSGSBASE` transition reads stale `FSGSBASE=0` from `info->cr4`, writes `FSGSBASE=0` back to hardware `%cr4`, and line 278 then sets `info->cr4.FSGSBASE = 1` -> **LEAD X44-0180-01**.
- `spec_ctrl.h:130-201` (`__spec_ctrl_enter_idle`, `spec_ctrl_exit_idle`): sets `info->shadow_spec_ctrl = 0` and `info->scf |= SCF_use_shadow` unconditionally without checking `X86_FEATURE_SC_MSR_IDLE`; any interrupt/NMI/#MC during idle exits via `SPEC_CTRL_EXIT_TO_XEN` (`spec_ctrl_asm.h:460-478`) writing `0` to `MSR_SPEC_CTRL`, and `spec_ctrl_exit_idle()` does not restore `MSR_SPEC_CTRL` when `!X86_FEATURE_SC_MSR_IDLE` -> **LEAD X44-0180-02**.
- `softirq.h:21-57` (`arch_set_softirq`): fast path (`old & softirq`) returns without `cmpxchg`/`smp_mb()`. All guest-reachable callers hold spinlocks (`timer.c`, `credit2.c`, `tasklet.c`, `sched/core.c`) or execute a locked bitop (`vcpu_unblock` in `vcpu_kick`); only `rcu_barrier()` (`rcupdate.c:229-230`, CPU-hotplug/boot/livepatch only, not guest-reachable) precedes `cpumask_raise_softirq` with a plain `atomic_set`.
- `pt-contig-markers.h:51-101`: both AMD-Vi (`iommu_map.c`) and VT-d (`vtd/iommu.c`) callers hold `hd->arch.mapping_lock`.
- `prot-key.h:63-73` (`wrpkrs`): caller `vmx_set_reg(MSR_PKRS)` (`vmx.c:2819`, outside chunk) calls cached `wrpkrs()` when `v == curr` despite un-intercepted hardware `MSR_PKRS` updates; impacts only guest self-emulation (not host or other domains).
- Leads: `X44-0180-01`, `X44-0180-02`.

## (e) Reference counts
- None of the 62 functions acquire or drop page, domain, or grant references (`get_page`, `put_page`, `get_domain`, `rcu_lock_domain_by_id`).
- Leads: none.

## (f) Error paths leaving state half-updated
- None of the 62 functions have multi-step fallible error returns; `write_cr4` (`processor.h:272-278`) and `__spec_ctrl_enter_idle`/`spec_ctrl_exit_idle` (`spec_ctrl.h:141-189`) leave hardware register and per-CPU shadow state inconsistent across interrupts (captured under `X44-0180-01` and `X44-0180-02`).
- Leads: `X44-0180-01`, `X44-0180-02`.

## (g) Hypercall continuations and preemption
- No hypercall continuation or guest-bounded loops exist in the chunk. Loops in `pt_update_contig_markers` are bounded to `<= 9` iterations (`CONTIG_LEVEL_SHIFT = 9`), and `arch_set_softirq` is a standard lock-free `cmpxchg` retry loop on one 64-bit word.
- Leads: none.

## (h) `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- `processor.h:254,256` (`write_cr4`): `ASSERT(!(val & X86_CR4_PGE) || !(val & X86_CR4_PCIDE))`; callers `pv_make_cr4` (`pv/domain.c:209-212`) and `switch_cr3_cr4` (`flushtlb.c:139-144`) enforce mutual exclusion before calling `write_cr4`.
- `pt-contig-markers.h:57-58` (`pt_update_contig_markers`): `ASSERT(idx < CONTIG_NR)` and `ASSERT(!(pt[idx] & CONTIG_MASK))`; callers mask `idx` to 9 bits and write fresh PTEs with `CONTIG_MASK` clear before calling.
- Indirect crash: `write_cr4` desync (`X44-0180-01`) causes an unhandled Ring-0 `#UD` -> `fatal_trap()` in `save_segments()` (`domain.c:1980`) or `fsgsbase.h:66-114`.
- Leads: `X44-0180-01`.

## (i) Uninitialized data copied to a guest
- No structures are copied to guest memory in this chunk (`arch_set_cr2` writes a full scalar `unsigned long` to `vcpu_info->arch.cr2`).
- Leads: none.

## (j) 32-bit compat translation; PV/HVM/PVH differences; other vCPUs
- `CONFIG_PV32=n` in Qubes `r44`, so `is_pv_32bit_vcpu()` is false (`ldt.h:16`, `shared.h:13-43`). `shared.h` checks `has_32bit_shinfo(d)` consistently across `arch_get_*`/`arch_set_*`.
- `prot-key.h`: `rdpkru()`/`wrpkru()` are reached only from HVM/PVH `current` context (host `CR4.PKE=1`), except dom0-only `gdbsx.c:37`; PV64 runs with `CR4.PKE=0` and `guest_pku_enabled()` returns false for PV.
- `processor.h` (`write_cr4`): PV64-specific `pv_make_cr4` path (`pv/emul-priv-op.c:845`) is the guest-reachable trigger for `X44-0180-01`; HVM/PVH guests do not modify host `%cr4`.
- Leads: `X44-0180-01`.

## (k) XSM checks
- Header-only low-level helpers with no direct hypercall entry points; callers enforce XSM/privilege checks (`mm.c:3837` checks `currd != pg_owner`; `domctl.c`/`sysctl.c` enforce dom0-only XSM before `psr_cmt_enabled`/`cr3_pa`/`cpuid`).
- Leads: none.

## (l) Chunk XSA history (including completeness of fixes)
- `nospec.h` (`XSA-453`, `7ef0084418e1`): lock-hardening `lfence` helpers (`arch_block_lock_speculation`, `barrier_lock_{true,false}`, `arch_lock_evaluate_nospec`) are complete; `opt_lock_harden` remains runtime opt-in (off by default, matching upstream XSA-453 policy).
- `processor.h` (`XSA-173`, `XSA-260`, `XSA-293`, `XSA-305`, `XSA-433`, `XSA-494`, `XSA-534`): re-checked the `XSA-293` (`eccc170053e4`) fix in `write_cr4()` (`processor.h:272-278`) and found it incomplete against re-entrant `write_cr4()` from `invalidate_interrupt` -> `do_tlb_flush()` -> **LEAD X44-0180-01**. Other XSA sites in `processor.h` (`tsx_init`, `tss64`, `pgtable_vcpu`, `enable_nmis`, `update_pb_opt_ctrl`) are complete.
- `spec_ctrl.h` (`XSA-254`, `XSA-267`, `XSA-273`, `XSA-297`, `XSA-320`, `XSA-404`, `XSA-407`, `XSA-422`, `XSA-426`, `XSA-455`, `XSA-456`, `XSA-471`): re-checked idle shadowing (`4c7e478d59` / `XSA-471` `01429bbb0a61`) in `__spec_ctrl_enter_idle()` and `spec_ctrl_exit_idle()` and found `SCF_use_shadow` is toggled unconditionally while `wrmsr` is gated on `X86_FEATURE_SC_MSR_IDLE`, causing `SPEC_CTRL_EXIT_TO_XEN` to zero `MSR_SPEC_CTRL` on idle wakeups -> **LEAD X44-0180-02**. `spec_ctrl_new_guest_context` (`XSA-422` `IBPB_NO_RET` RSB flush) and `__spec_ctrl_enter_idle_verw` (`XSA-471` VERW-before-MONITOR) are complete.
- Leads: `X44-0180-01`, `X44-0180-02`.

## `scope.tsv` reachability check
- All 13 headers are correctly classed `G`, with two minor precision notes:
  1. `psr.h`: `scope.tsv` cites `xen/arch/x86/domctl.c` (which is dom0-only `D0`), whereas the actual guest-reachable path is `domain.c:2140` -> `psr.c:764` (`psr_ctxt_switch_to` -> `psr_cmt_enabled()` on every context switch, though `psr_cmt` is NULL unless `psr=cmt` is configured).
  2. `processor.h`: class `G` is accurate overall, while the 7 built `cpuid*` helpers, `cr3_pa` (with `CONFIG_SHADOW_PAGING=n`), and `set_in_cr4` are boot/dom0/MCE-only.
