# Summary — XF44-0261

## Scope

- **Chunk:** `X44-0261`
- **Tree:** `r44` (Xen 4.22.0 + Qubes `qubes-vmm-xen` `main` patch queue; all three files are byte-identical in upstream `/srv/qubes-lab/repos/xen` `HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`, `4.23-dev-636-g119f9b8f47`)
- **Files:** `xen/arch/x86/acpi/cpufreq/acpi.c:1-495` (18 functions), `xen/arch/x86/acpi/cpufreq/amd-cppc.c:1-512` (18 functions), `xen/arch/x86/acpi/cpufreq/cpufreq.c:1-260` (5 functions); total 1,267 lines, 41 functions
- **Initial class:** `D0`
- **Final class:** `D0` (`0` class changes to `G`; 35 dom0/hardware-timer functions and 6 `__init` boot-only functions inside the `D0` files)

## Counts

- **Total functions:** 41
- **clean:** 0
- **lead:** 2 (0 security, 2 dom0-only memory-safety `code-note`)
- **unreachable:** 39 (33 dom0/hardware-timer only, 6 boot only)
- **not-built:** 0
- **Leads filed:** 2 (`X44-0261-01` and `X44-0261-02`, both `code-note`, `defect: medium`, `trigger under Qubes defaults: low`)
- **Class changes:** 0

## Gate verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0261 LEDGER.tsv`: `OK X44-0261 rows=41` (exit code 0)

## Findings overview

All 41 functions in chunk `X44-0261` remain non-G (`D0` / boot-only): every entry point is gated by boot initcalls/command-line parsing, `xsm_platform_op(XSM_PRIV)` (`XENPF_set_processor_pminfo`, S3 suspend/resume, CPU hotplug), `xsm_sysctl(XSM_PRIV)` (`XEN_SYSCTL_pm_op`), or the internal `ondemand` timer reading hardware `APERF`/`MPERF` counters with no guest-controlled inputs.

Two dom0-only memory-safety defects were identified and logged in `FINDINGS.md` as `code-note` leads:

1. **`X44-0261-01` (`xen/arch/x86/acpi/cpufreq/acpi.c:340`, `acpi_cpufreq_verify`):** Out-of-bounds heap read on `perf->states[perf->platform_limit]` because `set_px_pminfo()` persists `platform_limit` without checking `< state_count` and `acpi_cpufreq_verify()` indexes `perf->states[perf->platform_limit]` unchecked (same bug in `r43`, upstream `4.23-dev`, and sibling `powernow_cpufreq_verify` in chunk `X44-0262`).
2. **`X44-0261-02` (`xen/arch/x86/acpi/cpufreq/acpi.c:45`, `extract_io`):** Uninitialized heap memory read and mismatched indexing on `data->freq_table[i].frequency` (`xmalloc_array`) when `acpi_cpufreq_cpu_init()` skips duplicate or non-decreasing `_PSS` entries (`valid_states < perf->state_count`), leaving `data->freq_table[valid_states + 1 .. perf->state_count]` uninitialized (same bug in `r43` and upstream `4.23-dev`).

Additional non-memory-safety dom0-only observations (including `amd_get_cpc_freq()` omitting `*freq = res;` on its `cpc_mhz == 0` fallback path in `amd-cppc.c:144-167`) are documented in `FINDINGS.md`.

## Model record

From the session transcript (`/root/.omo/agent/sessions/--srv-lanes-XF44-0261--/2026-12-21T06-18-58-319Z_01a29740-d58e-70e4-a99c-5616cb451da9.jsonl`):

- **Input/scope inspection and caller/XSM tracing:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Class verification and line-by-line audit of all 41 functions:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Upstream, `r43`, `xsa-history.tsv`, tracker, and `xenidx.py` duplicate/variant checks:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Ledger, deliverables, and `ledger_check.py` verification:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Refusal fallbacks:** none
