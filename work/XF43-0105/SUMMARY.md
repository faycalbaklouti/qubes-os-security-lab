# Summary — XF43-0105 (`X43-0105`, `r43`, `xen/arch/x86/cpu/mwait-idle.c:1478-1930`)

## Counts

- Functions reviewed: 10
- Verdicts:
  - `clean`: 0
  - `lead`: 2 (both `code-note`, dom0/boot-option only; 0 security leads)
  - `unreachable`: 8 (6 boot only, 2 dom0 only)
  - `not-built`: 0
- Class changes: 4 (`BOOT` -> `D0`: `mwait_idle_state_table_from_acpi`, `mwait_idle_probe`, `mwait_idle_cpu_init`, `mwait_idle_init`; 0 moved to `G`; 6 confirmed `BOOT`)
- Ledger check: `OK X43-0105 rows=10` (`ledger_check.py`)

## Leads (`code-note`, non-security)

1. `X43-0105-01` (`xen/arch/x86/cpu/mwait-idle.c:1742`, also `:1758`): `mwait_idle_probe(true)` writes to `__ro_after_init preferred_states_mask` (line 88) after `init_done()` maps `.data.ro_after_init` read-only (`defect: high`, `trigger under Qubes defaults: low`). Removed in `r44`/`dev-qubes` when `preferred_states_mask` was dropped (`217db3fe62`), though `r44`/`dev-qubes` Qubes patch `0625`/`b80d15b058` has broader `__initdata`/`__ro_after_init`/`__init` runtime faults on the same path.
2. `X43-0105-02` (`xen/arch/x86/cpu/mwait-idle.c:1897`): `mwait_idle_init(..., true)` calls `__init hpet_broadcast_init()` (`xen/arch/x86/hpet.c:593`) after `init_done()` zeroes, unmaps, and frees `.init.text` when `!boot_cpu_has(X86_FEATURE_ARAT)` (`defect: high`, `trigger under Qubes defaults: low`). Still present in `r44` and `QubesOS/xen` `dev-qubes` (`119f9b8f47`, `mwait-idle.c:2029`).

## Non-lead notes (not security and not clear memory-safety bugs)

- Error-path memory leak: if `mwait_idle_state_table_from_acpi()` succeeds and allocates `state_table`, a subsequent failure in `mwait_idle_probe(true)` (lines 1713, 1720, 1724) or `mwait_idle_init(..., true)` (lines 1899, 1901) does not `xfree(state_table)`.
- Shift-width UB on malformed dom0 ACPI hint: `mwait_substates >> (state * 4)` (`mwait-idle.c:1819`) shifts a 32-bit `unsigned int` by `>= 32` if dom0 ACPI supplies an FFH address with top nibble `>= 7` (`state >= 8`); hardcoded tables stop at `0x64` (`state = 7`, shift 28), and on x86 `shr` masks the count mod 32 without memory corruption.
- Startup ordering in `set_cx_pminfo` (`xen/arch/x86/acpi/cpu_idle.c:1398-1409`, outside this chunk): `mwait_idle_init()` installs `pm_idle = mwait_idle` before `set_cx_pminfo()` calls `mwait_idle_cpu_init(CPU_UP_PREPARE/CPU_ONLINE)` across already-online present CPUs without locking `processor_powers[cpu]` or `per_cpu(menu_devices, cpu)`, though all array accesses stay within fixed-size buffers.

## Model record

From `/srv/lanes/XF43-0105/out.jsonl`:

- Source review, class check, duplicate/variant checks, and internal lane deliverables (`LEDGER.tsv`, `LEDGER.times`, `FINDINGS.md`, `CLASS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (no refusal fallback occurred; no fix code or public/user-facing prose written).
