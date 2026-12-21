# Summary — XF43-0006 (Chunk X43-0006)

## Scope & Reachability Note
- Chunk: `X43-0006` (`r43`, Xen 4.19.6-9, class `G`)
- Files: `xen/arch/x86/oprofile/op_model_p4.c:1-721` (9 functions), `xen/arch/x86/oprofile/op_model_ppro.c:1-346` (11 functions), `xen/arch/x86/oprofile/xenoprof.c:1-106` (4 functions)
- `scope.tsv` discrepancy: `scope.tsv` lists reachability via `xenoprof_op` only. In `r43`, `HYPERVISOR_xenoprof_op` is PV64-only (`hypercall-defs.c:269`; `CONFIG_PV32` is unset and HVM/PVH have `-`), and every sub-op reaching this chunk (`counter`, `ibs_counter`, `reserve_counters`, `setup_events`, `enable_virq`, `start`, `stop`) is restricted to dom0 (`xenoprof_primary_profiler`, `xen/common/xenoprof.c:647-651,704`). However, `op_model_ppro.c` is directly reachable by any HVM or PVH guest on Intel VMX via `vmx_msr_read_intercept()` (`vmx.c:3409` -> `passive_domain_do_rdmsr()`), `vmx_msr_write_intercept()` (`vmx.c:3723` -> `passive_domain_do_wrmsr()`), and `vmx_vcpu_destroy()` (`vmx.c:681` -> `passive_domain_destroy()`), because `nmi_init()` initializes `model = &op_arch_perfmon_spec` unconditionally at boot on Intel CPUs with `cpu_has_arch_perfmon`.

## Function Counts (LEDGER.tsv)
- Total functions: 24
- `clean`: 2 (`ppro_is_arch_pmu_msr`, `ppro_free_msr`)
- `lead`: 3 (`ppro_allocate_msr`, `ppro_load_msr`, `ppro_save_msr` — covering 2 distinct defect leads in `FINDINGS.md`)
- `unreachable`: 19 (9 in `op_model_p4.c`, 6 in `op_model_ppro.c`, 4 in `xen/arch/x86/oprofile/xenoprof.c`)
- `not-built`: 0
- `ledger_check.py`: `OK X43-0006 rows=24`

## Leads by Confidence / Ratings (2 distinct leads, both `r43`-only; xenoprof deleted in `r44` / upstream commit `69e8aaf9cce2`)
1. `LEAD X43-0006-01` (`xen/arch/x86/oprofile/op_model_ppro.c:237`, `ppro_allocate_msr`) — `defect: high`, `trigger under Qubes defaults: low`
   - `ppro_allocate_msr()` unconditionally overwrites `vpmu->context` and calls `vpmu_clear(vpmu)` without checking `is_passive()` or `VPMU_CONTEXT_ALLOCATED` and without `vpmu->vpmu_lock`. Any HVM/PVH guest on Intel hardware with `num_counters >= 5` (8 counters under Qubes's default `smt=off`) triggers it via `RDMSR(0x18a..0x18d)` because `vmx_msr_read_intercept()` only handles `MSR_P6_EVNTSEL(0..3)`.
   - Under Qubes defaults (`vpmu=0`), this allocates a bounded 128 bytes/vCPU on the Xen heap (freed on `vmx_vcpu_destroy()`) and returns `0` instead of `#GP` (previously observed by `EXP-U26`).
   - Under non-default `vpmu=1` (`XENPMU_MODE_SELF`, marked "Not security supported" in `SUPPORT.md:851`), clobbering `vpmu->context` and clearing `VPMU_CONTEXT_ALLOCATED` leaks `core2_vpmu_cxt`, `vpmu->priv_context`, and `PMU_OWNER_HVM`, and causes `vpmu_arch_destroy()` (`vpmu.c:505`) to skip `vpmu_clear_last()` (`vpmu.c:515-518`), leaving a dangling `per_cpu(last_vcpu, pcpu)` pointer dereferenced as a use-after-free in `cpu_callback()` (`vpmu.c:788-801`) on CPU offline / S3 suspend (new beyond `EXP-U26`). Also lacks a compiler barrier before `VPMU_PASSIVE_DOMAIN_ALLOCATED` relative to NMI-context `ppro_check_ctrs()`, and swaps `vcpu_id`/`domain_id` in its OOM `printk`.
2. `LEAD X43-0006-02` (`xen/arch/x86/oprofile/op_model_ppro.c:265`, `ppro_load_msr` and `ppro_save_msr`) — `defect: medium`, `trigger under Qubes defaults: medium`
   - `ppro_is_arch_pmu_msr()` computes signed `int index` directly from guest `ECX` MSR address and `ppro_load_msr()` (`:265,268`) / `ppro_save_msr()` (`:281,284`) index `vcpu_vpmu(v)->context[index]` without `array_index_nospec(index, num_counters)`, unlike Xen's own MSR handlers (`hvm.c:3620-3639`, `msr.c:288,602`).
   - Directly reachable under Qubes 4.3 defaults (`CONFIG_XENOPROF=y`, `smt=off`, `vpmu=0`) on modern Intel CPUs with `num_counters >= 5` via `RDMSR(0x18a)` allocation/training followed by out-of-bounds `RDMSR` (eIBRS native indirect call path; no direct second dependent load inside Xen; not previously reported in tracker).

## Model Record (from session transcript)
- Source review, ledger, checklist, duplicate/variant checks, and report: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; 100% of assistant turns in session transcript; no refusal fallbacks occurred; no code or patches written).
