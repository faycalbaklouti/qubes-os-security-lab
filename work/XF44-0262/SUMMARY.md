# Summary — XF44-0262 (Chunk X44-0262)

- **Chunk:** `X44-0262` | tree `r44` (Xen 4.22.0 + Qubes `main` patch queue) | setup class `D0`
- **Files reviewed:** `xen/arch/x86/acpi/cpufreq/hwp.c:1-594` (20 functions), `xen/arch/x86/acpi/cpufreq/powernow.c:1-318` (10 functions) — 912 lines, 30 functions total.

## Counts

| Metric | Count |
|---|---:|
| Total functions | 30 |
| `unreachable` | 27 (21 dom0-only / hardware-event, 6 boot-only `__init`) |
| `lead` | 3 (all 3 `code-note`, 0 guest-reachable security leads) |
| `clean` | 0 |
| `not-built` | 0 |
| Class changes (`D0` -> `G`) | 0 |

## Leads

All three leads are clear memory-safety defects in `xen/arch/x86/acpi/cpufreq/powernow.c` reachable only from dom0 / host ACPI firmware input (`code-note`, not security under the Qubes OS threat model). All three are also present in `r43` and in newest upstream `QubesOS/xen` (`dev-qubes` `HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`, `4.23-dev-636-g119f9b8f47`).

| Lead ID | Location | Class | Defect | Trigger under Qubes defaults | Summary |
|---|---|---|---|---|---|
| `X44-0262-01` | `xen/arch/x86/acpi/cpufreq/powernow.c:115` | `code-note` | `high` | `low` | `powernow_cpufreq_target()` passes 3-bit hardware P-state ID (`control & 7`) stored in `freq_table[].index` (`powernow.c:263`) to `cpufreq_statistic_update()` as a `_PSS` index, causing out-of-bounds heap writes to `pxpt->u.pt[]` and `pxpt->u.trans_pt[]` whenever `(control & 7) >= perf->state_count`. |
| `X44-0262-02` | `xen/arch/x86/acpi/cpufreq/powernow.c:196` | `code-note` | `medium` | `low` | `powernow_cpufreq_verify()` indexes `perf->states[perf->platform_limit]` without checking `platform_limit < state_count`, while `set_px_pminfo()` stores unchecked 32-bit `platform_limit` before `cpufreq_add_cpu()` and before `cpufreq_limit_change()` rejects invalid `_PPC` updates. Sibling variant of `X44-0261-01` (`acpi.c:340`). |
| `X44-0262-03` | `xen/arch/x86/acpi/cpufreq/powernow.c:284` | `code-note` | `medium` | `low` | `powernow_cpufreq_cpu_init()` assigns `policy->cur = data->freq_table[i].frequency` using post-loop index `i` into uninitialized `xmalloc_array` `freq_table`, reading 4 bytes of uninitialized Xen heap memory whenever any `_PSS` entry is skipped (`valid_states < i`), and reading `CPUFREQ_TABLE_END` (`~1U`) otherwise. |

## Non-memory-safety notes (not leads)

- `hwp.c:489,521` (`set_hwp_para`): `cleared_act_window` is set but never read; setting `maximum = 0` via `XEN_SYSCTL_CPPC_SET_MAXIMUM` makes subsequent `get_hwp_para()` / `set_hwp_para()` return `-ENODATA` / `-ENOENT` until re-initialization. No memory-safety impact.
- `powernow.c:312` (`powernow_register_driver`): declared returning `unsigned int` while returning `-ENODEV` / `int` from `cpufreq_register_driver()`. No memory-safety impact.

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0262 LEDGER.tsv`: `OK X44-0262 rows=30` (exit 0).
- `LEDGER.times`: 30 timestamped rows matching the 30 functions in source order.
- `FINDINGS.md`: all 3 `## LEAD` headers verified against `wave_status.py` `LEAD_RE`.

## Model record

From this session's transcript (`$PI_SESSION_FILE`):

- Source review, class check, caller tracing, duplicate search, variant search, ledger and internal lane notes: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), 100% of assistant turns; no refusal fallbacks, no subagents.
- Scope: source review and internal lane deliverables only (no submitted code, no submitted prose, no public posts, no lab tests).
