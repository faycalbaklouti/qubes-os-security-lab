# Summary: Lane XF44-0375 (Chunk X44-0375)

## Scope

- **Chunk:** `X44-0375` (`tree r44`, `class BOOT`, `388 lines`, `6 functions`)
- **Files reviewed:**
  - `xen/drivers/acpi/utilities/utglobal.c:1-207` (`2` functions + global tables)
  - `xen/drivers/acpi/utilities/utmisc.c:1-181` (`4` functions)
- **Compared against:** `r43` (`xen/drivers/acpi/utilities/{utglobal,utmisc}.c`) and newest upstream `aws:/srv/qubes-lab/repos/xen` (`119f9b8f47a2`).

## Counts

| Metric | Count | Details |
|---|---:|---|
| Functions reviewed | 6 | 100% of `chunks/X44-0375.tsv` (`ledger_check.py`: `OK X44-0375 rows=6`) |
| `clean` | 0 | All compiled non-lead functions are boot-only (`unreachable`) |
| `lead` | 1 | `LEAD X44-0375-01` (`code-note`, non-security, `acpi_ut_validate_exception` at `utmisc.c:90`) |
| `unreachable` | 4 | `acpi_format_exception`, `acpi_ut_error`, `acpi_ut_warning`, `acpi_ut_info` (all `__init`, boot only) |
| `not-built` | 1 | `acpi_ut_get_region_name` (`#ifdef ACPI_DEBUG_OUTPUT`, not defined in Xen build) |
| Class changes | 0 | Chunk and all 6 functions remain `BOOT` (no guest, stubdom, driver-domain, or post-boot `dom0` path) |
| Queued submissions | 0 | Non-security `code-note` only; no JUDGE-QUEUE items or `proof-for-publish/` folders queued |

## Leads Summary

- **`LEAD X44-0375-01`** (`xen/drivers/acpi/utilities/utmisc.c:90`, `code-note`, not security): `acpi_ut_validate_exception(acpi_status status)` checks `sub_status <= AE_CODE_{PGM,TBL,AML,CTRL}_MAX` without checking `sub_status != 0` before indexing `acpi_gbl_exception_names_{pgm,tbl,aml,ctrl}[sub_status - 1]`. Because `acpi_status` (`sub_status`) is `u32`, `status` values `{0x1000, 0x2000, 0x3000, 0x4000}` underflow `sub_status - 1` to `0xFFFFFFFFU` and read `0xFFFFFFFFULL * sizeof(char *)` (~32 GiB) past the `.init.data` array. Confined to `__init` boot-only code (`utmisc.init.o`) and current boot callers (`erst_init`, `acpi_hest_init` -> `acpi_get_table_phys`) only pass defined non-zero `AE_*` codes.
  - `defect: low`
  - `trigger under Qubes defaults: low`
  - `confidence: high`
- **Additional non-lead note:** `acpi_ut_warning()` (`utmisc.c:162-163`) calls `va_end(args)` twice back-to-back (ISO C99 <public-ip> UB, lowered to a no-op by GCC on x86-64; not a memory-safety defect).

## Models Used (verified from session transcript)

- **Source inspection, caller/reachability tracing, per-function bug audit, `LEDGER.tsv` / `LEDGER.times` generation, and duplicate/variant search:** `ai-gateway/gemini/gemini-4-neon`
- **Deliverable documentation (`CLASS.md`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`), remote sync to `aws`, and final `ledger_check.py` gate verification:** `ai-gateway/gemini/gemini-4-carbon` (automatic retry fallback after `ai-gateway/gemini/gemini-4-neon` failed)
