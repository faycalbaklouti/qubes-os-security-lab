# Summary — XF44-0180 (Xen chunk X44-0180, tree r44)

## Function counts (`LEDGER.tsv`)
- Total functions: 62
- `clean`: 42
- `lead`: 3 (`write_cr4`, `__spec_ctrl_enter_idle`, `spec_ctrl_exit_idle` — 2 distinct defects)
- `unreachable`: 11 (`cpuid_count`, `cpuid`, `cpuid_eax`, `cpuid_ebx`, `cpuid_ecx`, `cpuid_edx`, `cpuid_count_ebx`, `cr3_pa`, `set_in_cr4`, `wrpkrs_and_cache`, `init_shadow_spec_ctrl_state`)
- `not-built`: 6 (`cpuid_count_edx`, `cr3_pcid`, `tsx_init`, `psr_ctxt_switch_to`, `psr_domain_init`, `psr_domain_free`)
- Ledger gate: `ledger_check.py X44-0180 LEDGER.tsv` -> `OK X44-0180 rows=62`

## Leads by confidence
1. **High confidence (defect: high, trigger under Qubes defaults: high):** `X44-0180-02` (`xen/arch/x86/include/asm/spec_ctrl.h:141,175`) — `__spec_ctrl_enter_idle()` unconditionally sets `info->shadow_spec_ctrl = 0` and `info->scf |= SCF_use_shadow` even when `X86_FEATURE_SC_MSR_IDLE` is unset (all Intel eIBRS CPUs and all Intel CPUs under Qubes default `smt=off`). Wake IRQs on `safe_halt()`/`sti_mwait_cli` and NMIs/#MCs during `mwait` exit via `SPEC_CTRL_EXIT_TO_XEN`, zeroing hardware `MSR_SPEC_CTRL`, and `spec_ctrl_exit_idle()` does not restore it. Unfixed in `r44`, `r43`, and upstream Xen 4.23-unstable (`119f9b8f47`).
2. **High defect / Medium Qubes trigger (defect: high, trigger under Qubes defaults: medium):** `X44-0180-01` (`xen/arch/x86/include/asm/processor.h:248`) — `write_cr4()` runs with IRQs enabled from PV64 `MOV CR4` (`pv/emul-priv-op.c:845`). An `invalidate_interrupt` -> `do_tlb_flush()` (`flushtlb.c:93-96`) firing between `mov %[val], %%cr4` (line 274) and `info->cr4 = val` (line 278) on a `0 -> 1` `FSGSBASE` transition writes stale `FSGSBASE=0` to hardware `%cr4`, while line 278 writes `FSGSBASE=1` to `info->cr4`, causing a Ring-0 `#UD` host crash on the next `rdfsbase`/`wrfsbase`/`rdgsbase`/`wrgsbase`. Affects bare-metal AMD Zen 1/Zen 2 (and `!use_invpcid && !xpti` hosts) from a PV64 stubdom. Unfixed in `r44`, `r43`, and upstream Xen 4.23-unstable (`119f9b8f47`).

## Non-security / `scope.tsv` notes
- `scope.tsv` correctly classes all 13 headers as `G`; `psr.h` reaches guest context via `psr_ctxt_switch_to` (`psr.c:764`, called from `domain.c:2140`) rather than dom0-only `domctl.c`.
- Outside-chunk note: `vmx_set_reg(MSR_PKRS)` (`vmx.c:2819`) calls cached `wrpkrs()` when `v == curr` (self-emulation impact only); `rcu_barrier()` (`rcupdate.c:229-230`, non-guest hotplug/boot path) relies on a StoreLoad barrier not present on `arch_set_softirq()`'s fast path (`softirq.h:31-33`).

## Deliverables
- `/srv/qubes-lab/runs/completion-20261212/XF44-0180/{LEDGER.tsv,LEDGER.times,CHECKLIST.md,FINDINGS.md,SUMMARY.md,STATUS}` (mirrored locally in `/srv/lanes/XF44-0180/`).
- No `proof-for-publish/` folders (source review lane only; no lab tests or PoC code).

## Model record (from session transcript)
- Source audit, ledgering, checklist, duplicate/variant analysis, and summary: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant turns; no refusal fallbacks).
