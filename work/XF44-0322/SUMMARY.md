# Summary — Chunk X44-0322 (Lane XF44-0322)

## Scope
- Tree: `r44` (`/srv/lanes/xenwave/trees/r44`), Xen 4.22.0 + qubes-vmm-xen `main` queue (`0500-xsa515.patch` on `xen/arch/x86/cpu/amd.c:894-899`).
- Files reviewed: `xen/arch/x86/cpu/amd.c:1-1375` (33 functions), `xen/arch/x86/cpu/centaur.c:1-61` (2 functions).
- `ledger_check.py X44-0322 LEDGER.tsv`: `OK X44-0322 rows=35` (exit 0).
- `LEDGER.times`: 35 per-function timestamps recorded sequentially in source order (`2026-12-21T01:25:31Z` to `2026-12-21T01:39:08Z`).

## Function Verdict Counts
- Total functions: 35
- `clean`: 7 (`wrmsr_amd`, `amd_ctxt_switch_masking`, `amd_set_cpuid_user_dis`, `cpu_has_amd_erratum`, `set_legacy_ssbd`, `core_set_legacy_ssbd`, `amd_set_legacy_ssbd`)
- `lead`: 1 (`amd_init_ssbd`)
- `unreachable`: 27 (`rdmsr_amd_safe`, `wrmsr_amd_safe`, `_probe_mask_msr`, `probe_masking_msrs`, `amd_init_levelling`, `disable_c1_ramping`, `disable_c1e`, `amd_check_disable_c1e`, `check_syscfg_dram_mod_en`, `amd_get_topology`, `amd_parse_freq`, `amd_process_freq`, `early_init_amd`, `amd_log_freq`, `amd_setup_legacy_ssbd`, `amd_init_spectral_chicken`, `detect_zen2_null_seg_behaviour`, `fam17_disable_c6`, `zenbleed_use_chickenbit`, `amd_init_de_cfg`, `amd_init_fp_cfg`, `amd_init_lfence_dispatch`, `amd_check_bp_cfg`, `init_amd`, `amd_check_erratum_1474`, `init_c3`, `init_centaur`)
- `not-built`: 0 (all 35 functions are compiled in the Qubes `r44` build)

## Leads by Confidence
- High defect / low trigger under Qubes defaults (1):
  - `X44-0322-01` (`xen/arch/x86/cpu/amd.c:700`, `amd_init_ssbd()`): writes core-scoped `MSR_AMD64_LS_CFG` bit 10 without acquiring `ssbd_ls_cfg[core].lock` or checking `ssbd_ls_cfg[core].count` during runtime SMT sibling `cpu_up()` (and runs in `init_amd()` before `amd_get_topology()`), racing with `core_set_legacy_ssbd()` driven by an HVM/PVH guest's `MSR_VIRT_SPEC_CTRL` writes on the peer sibling. Causes deterministic silent SSBD loss / refcount desync and a host `BUG_ON` (`amd.c:780`) or `panic` (`amd.c:703`) crash on concurrent writes. Identical in `r43` (`amd.c:720-741`) and unfixed in upstream `dev-qubes`; same call order in `hygon.c:40`. Trigger under Qubes defaults is `low` because runtime sibling online requires a dom0-initiated hotplug/SMT-enable/core-parking hypercall and Qubes ships `smt=off`.

## `scope.tsv` Reachability Corrections
- `xen/arch/x86/cpu/centaur.c` (`BOOT`): accurate.
- `xen/arch/x86/cpu/amd.c` (`G`): class is right, but `scope.tsv` missed four additional guest-reachable/runtime functions beyond `amd_set_legacy_ssbd()` and `core_set_legacy_ssbd()`:
  - `amd_ctxt_switch_masking()` (`amd.c:165-206`) and `wrmsr_amd()` (`amd.c:84-89`) via `ctxt_switch_levelling()` (`domain.c:2213`, `pv/emul-priv-op.c:846`);
  - `amd_set_cpuid_user_dis()` (`amd.c:306-318`) via `ctxt_switch_levelling()` (`common.c:189` from `domain.c:2213`, `pv/emul-priv-op.c:846`, `msr.c:534`);
  - `cpu_has_amd_erratum()` (`amd.c:324-363`) via guest `fsincos` emulation (`x86_emulate/fpu.c:136`);
  - `set_legacy_ssbd()` (`amd.c:653-683`) via `core_set_legacy_ssbd()` (`amd.c:767,780`);
  - plus runtime execution of `init_amd()`/`amd_init_ssbd()` on S3 resume and dom0 CPU online, and `amd_check_disable_c1e()`/`disable_c1e()` on dom0 ACPI `SMI_CMD` port writes.

## Model Record
- Every step of this session (chunk source review, caller tracing, bug-class pass, XSA history audit, duplicate/variant checks, ledger validation, and report writing) ran on `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`, verified from session transcript `$PI_SESSION_FILE`; no refusal fallback occurred).
- No fix code, patches, PRs, issues, mails, or public proof folders were written or queued (source-review finder lane only).
