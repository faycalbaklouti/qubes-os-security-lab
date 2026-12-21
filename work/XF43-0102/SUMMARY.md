# Summary — XF43-0102 (Chunk `X43-0102`)

Chunk: `X43-0102` | tree `r43` (Xen 4.19.6 + Qubes `release4.3` rel 9, including `0500-xsa515.patch`) | class `G` | `xen/arch/x86/cpu/amd.c:1-1413` | 32 functions

## Function counts
- Total functions: 32 (`ledger_check.py`: `OK X43-0102 rows=32`)
- `clean`: 7 (`wrmsr_amd`, `amd_ctxt_switch_masking`, `amd_set_cpuid_user_dis`, `cpu_has_amd_erratum`, `set_legacy_ssbd`, `core_set_legacy_ssbd`, `amd_set_legacy_ssbd`)
- `lead`: 1 (`amd_init_ssbd`)
- `unreachable`: 24 (`rdmsr_amd_safe`, `wrmsr_amd_safe`, `get_cpuidmask`, `_probe_mask_msr`, `probe_masking_msrs`, `amd_init_levelling`, `disable_c1_ramping`, `disable_c1e`, `amd_check_disable_c1e`, `check_syscfg_dram_mod_en`, `amd_get_topology`, `amd_log_freq`, `early_init_amd`, `amd_setup_legacy_ssbd`, `amd_init_spectral_chicken`, `detect_zen2_null_seg_behaviour`, `fam17_disable_c6`, `zenbleed_use_chickenbit`, `amd_init_de_cfg`, `amd_init_fp_cfg`, `amd_init_lfence_dispatch`, `amd_check_bp_cfg`, `init_amd`, `amd_check_erratum_1474`)
- `not-built`: 0 (all 32 functions have `built=yes`)

## Leads by confidence
- **High defect / Low trigger under Qubes defaults (1):**
  - `X43-0102-01` (`xen/arch/x86/cpu/amd.c:735`, `amd_init_ssbd()`): writes core-scoped `MSR_AMD64_LS_CFG` bit 10 without acquiring `ssbd_ls_cfg[core].lock` or checking `ssbd_ls_cfg[core].count` during runtime SMT sibling `cpu_up()` (and `init_amd()` invokes `amd_init_ssbd()` at line 1156 before `amd_get_topology()` at line 1263 computes `phys_proc_id`/`cpu_core_id`). Races with guest-driven `core_set_legacy_ssbd()` on the peer SMT sibling to deterministically drop hardware SSBD / desynchronize `status->count`, or crash the host via `BUG_ON(!set_legacy_ssbd(c, enable))` (`amd.c:815`) or `panic("CPU feature mismatch: no legacy SSBD\n")` (`amd.c:738`). Identical in `r44` (already logged in tracker as `work/XF44-0322/FINDINGS.md`, `X44-0322-01`), unfixed in upstream `dev-qubes`, and duplicated in `xen/arch/x86/cpu/hygon.c:39`. Trigger under Qubes defaults is `low` because Qubes appends `smt=off` to Xen boot options (`qubes-vmm-xen/xen.spec.in:769-779`), so reaching it requires legacy-SSBD AMD Fam17h Zen1 / Hygon Fam18h hardware plus a dom0 runtime sibling-online event (`xen-hptool smt-enable` or `cpu-online`).

## Verification of `scope.tsv` reachability note
- `xen/arch/x86/cpu/amd.c` class `G` is correct, and the `r43`-specific patch `0500-xsa515.patch` (`zenbleed_use_chickenbit()` at `amd.c:929-934`) was verified complete with no remaining inversion.
- `scope.tsv` only listed `amd_set_legacy_ssbd()` and `core_set_legacy_ssbd()` as guest-reachable. Five additional runtime/guest-reachable functions exist in `amd.c`:
  - `set_legacy_ssbd()` (`amd.c:688-718`) via `core_set_legacy_ssbd()` (`amd.c:802,815`);
  - `amd_init_ssbd()` (`amd.c:720-741`) via runtime SMT sibling `cpu_up()` racing with peer guest `MSR_VIRT_SPEC_CTRL` writes;
  - `amd_ctxt_switch_masking()` (`amd.c:218-259`) and `wrmsr_amd()` (`amd.c:94-99`) via `ctxt_switch_levelling()` (`common.c:204` <- `domain.c:2147`, `pv/emul-priv-op.c:841`);
  - `amd_set_cpuid_user_dis()` (`amd.c:392-404`) via `ctxt_switch_levelling()` (`common.c:198` <- `domain.c:2147`, `pv/emul-priv-op.c:841`);
  - `cpu_has_amd_erratum()` (`amd.c:410-449`) via `x86_emulate/fpu.c:136` (guest `fsincos` emulation).

## Model record
Verified from `/srv/lanes/XF43-0102/out.jsonl`:
- Exhaustive source review, caller tracing, bug-class checklist, duplicate/variant analysis, and ledger/report generation: `ai-gateway/gemini/gemini-4-neon` (reasoning effort `xhigh`; no refusal fallback occurred).
- No patches, upstream submissions, or user-facing prose were written (source review only).
