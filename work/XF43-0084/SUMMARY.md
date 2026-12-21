# Summary — XF43-0084 (`X43-0084`)

- **Chunk:** `X43-0084` | tree `r43` | original class `D0` | `xen/arch/x86/acpi/cpu_idle.c:1-1437` | 36 functions
- **Gate check:** `python3 /srv/lanes/xenwave/ledger_check.py X43-0084 LEDGER.tsv` -> `OK X43-0084 rows=36`

## Counts

| Metric | Count |
|---|---:|
| Total functions | 36 |
| `clean` | 17 |
| `lead` | 2 (`X43-0084-01` G-class security [duplicate of `XF44-0190`], `X43-0084-02` D0 `code-note`) |
| `unreachable` | 16 (14 D0, 2 BOOT) |
| `not-built` | 1 (`print_cx_pminfo`, `DEBUG_PM_CX` undefined) |
| Class changes | 20 (18 `D0 -> G`, 2 `D0 -> BOOT`) |

## Leads

- `X43-0084-01` (`acpi_processor_idle`, `cpu_idle.c:759`): security (`defect: high`, `trigger under Qubes defaults: medium`); duplicate of `XF44-0190` in `r44`, confirmed present in `r43`.
- `X43-0084-02` (`set_cx_pminfo`, `cpu_idle.c:1405`): `code-note` (`defect: medium`, `trigger under Qubes defaults: low`); dom0-only non-canonical `memset` via `INVALID_PERCPU_AREA` in Qubes patch `0627` (`b80d15b058`).

## Models Used

From this session's transcript (`PI_PROVIDER=ai-gateway`, `PI_MODEL=gemini/gemini-4-neon`, `PI_REASONING_LEVEL=xhigh`, no refusal fallbacks):
- Reachability / class check, source audit, ledger, checklist, duplicate/variant checks, and lane notes: `ai-gateway/gemini/gemini-4-neon` (`xhigh`).
