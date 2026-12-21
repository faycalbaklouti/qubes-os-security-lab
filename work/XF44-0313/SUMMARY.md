# Summary - XF44-0313 (Chunk X44-0313)

- **Chunk:** `X44-0313` | tree `r44` (Xen 4.22.0 + Qubes `main` patch queue) | setup class `D0`
- **File reviewed:** `xen/include/acpi/cpufreq/cpufreq.h:1-429` (429 lines, 4 functions)

## Counts

| Metric | Count |
|---|---:|
| Total functions | 4 |
| `unreachable` | 2 (`cpufreq_verify_within_limits`, `cpufreq_is_governorless`; both dom0-only) |
| `not-built` | 1 (`hwp_active` `#else` stub at line 404; `CONFIG_INTEL=y` selects `hwp.c:114`) |
| `lead` | 1 (`__cpufreq_governor`, `code-note` only, 0 guest-reachable security leads) |
| `clean` | 0 |
| Class changes (`D0` -> `G`) | 0 |

## Leads

One clear memory-safety defect reachable only from dom0 / host ACPI firmware paths (`code-note`, not security under the Qubes OS threat model). Present in `r44`, `r43`, and newest upstream `QubesOS/xen` (`HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`, `4.23-dev-636-g119f9b8f47`).

| Lead ID | Location | Class | Defect | Trigger under Qubes defaults | Summary |
|---|---|---|---|---|---|
| `X44-0313-01` | `xen/include/acpi/cpufreq/cpufreq.h:288` | `code-note` | `medium` | `low` | `__cpufreq_governor()` unconditionally dereferences `policy->governor->governor`, crashing Xen with a NULL pointer dereference when `cpufreq_add_cpu()` clears `policy->governor = NULL` (`cpufreq.c:395`) and fails `__cpufreq_set_policy()` on a shared `SW_ALL`/`SW_ANY` `_PSD` domain (`cpufreq.c:419-430`), followed by `cpufreq_limit_change()` or a retry of `cpufreq_add_cpu()` falling through `__cpufreq_set_policy()` (`utility.c:257,283`). |

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0313 LEDGER.tsv`: passed (`OK X44-0313 rows=4`).
- `FINDINGS.md` `## LEAD` header verified against `wave_status.py` `LEAD_RE`.

## Model provenance (from session transcript)

- **Class check, source review, duplicate/variant check, and deliverable writing (all assistant turns):** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, no refusal fallbacks).
- No fix code, upstream prose, or public submission text was written (internal source-review lane only).
