# Summary for XF44-0287 (chunk `X44-0287`, `xen/arch/x86/psr.c:1-1479`, tree `r44`)

## Counts

- Total functions in chunk: 39 (all `built=yes`)
- Class changes: 0 (all 39 functions confirmed D0)
- LEDGER.tsv verdicts:
  - `unreachable`: 33
  - `lead` (`code-note`, dom0-only memory-safety): 6 (`free_socket_resources`, `psr_get_info`, `psr_get_val`, `get_socket_cpu`, `write_psr_msrs`, `psr_set_val`)
  - `clean`: 0
  - `not-built`: 0
- Leads in `FINDINGS.md`: 2 (`code-note`, dom0-only; 0 security leads)
  - `X44-0287-01` (`xen/arch/x86/psr.c:890`): `code-note` — unchecked NULL dereference on `d->arch.psr_cos_ids` in `psr_get_val()` and `psr_set_val()` (`defect: medium`, `trigger under Qubes defaults: low`)
  - `X44-0287-02` (`xen/arch/x86/psr.c:238`): `code-note` — missing CPU hotplug synchronization between `free_socket_resources()` / `cpu_smpboot_free()` and PSR accessors causing heap UAF on `struct feat_node`, unchecked `ERR_PTR`/NULL dereference in `write_psr_msrs()`, `socket_cpumask` NULL/UAF dereference in `get_socket_cpu()`, and `cos_ref` underflow (`defect: high`, `trigger under Qubes defaults: low`)

## Minor non-memory-safety observations (not reported as leads)

- `opt_cos_max` defaults to `MAX_COS_REG_CNT` (`128`, `psr.c:184`) and `parse_psr_param()` (`psr.c:622`) does not clamp `cos_max:` to `MAX_COS_REG_CNT - 1` (`127`), whereas `cos_ref[]` and `cos_reg_val[]` hold `128` elements indexed `0..cos_max`. On SDM-compliant Intel hardware `CPUID.(0x10, 1|2|3):EDX[15:0] <= 127` bounds `feat->cos_max`, so this is not triggerable on compliant Intel CPUs.
- `psr_assoc_init()` (`psr.c:760`) and `init_psr_cmt()` (`psr.c:658`) compute masks with `get_count_order(cos_max)` / `get_count_order(ebx)` rather than `cos_max + 1` / `ebx + 1` (dropping the top bit when the maximum ID is a power of 2, and producing shift UB `1ULL << -1` if `cos_max == 0` with `info->feat_init == true` or `ebx == 0`).
- `psr_alloc_rmid()` (`psr.c:690`) and `psr_free_rmid()` (`psr.c:721`) state `Called with domain lock held`, whereas `arch_do_domctl()` holds `domctl_lock` (not `domain_lock(d)`) and `arch_domain_destroy()` holds neither; no OOB or UAF results.
- `mba_sanitize_thrtl()` (`psr.c:554`) uses signed `1 << (fls(*thrtl) - 1)` instead of `1U << ...` when `*thrtl >= 0x80000001U`.
- `psr_ctxt_switch_to()` (`psr.c:808`) skips writing `MSR_IA32_PSR_ASSOC` when `reg == psra->val`; stale cache across S3 resume was already recorded in `XV-029/VARIANTS.md`.

## Validation

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0287 LEDGER.tsv` -> `OK X44-0287 rows=39` (exit 0).

## Model record (from session transcript)

- Source review, class check, ledger authoring, duplicate check, and deliverables: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant turns; no refusal fallbacks).
