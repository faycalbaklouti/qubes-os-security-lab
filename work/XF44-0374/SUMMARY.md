# Summary — XF44-0374 (Chunk X44-0374)

- **Chunk:** `X44-0374` (`tree r44`, Xen 4.22.0 + `qubes-vmm-xen` `main` `9b0525df4bcc`, initial class `BOOT`)
- **File reviewed in full (272 lines):** `xen/drivers/acpi/tables/tbxfroot.c:1-272` (3 functions, all `built=yes`, 0 Qubes patches, 0 historical XSAs; byte-identical in `r43` and newest upstream `QubesOS/xen` HEAD `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`)

## Counts

| Metric | Count |
|---|---:|
| Functions reviewed | 3 |
| `clean` | 0 |
| `lead` (`code-note`, 0 security) | 1 |
| `unreachable` | 2 |
| `not-built` | 0 |
| Class changes (`BOOT` -> `G` or `D0`) | 0 |
| Functions remaining `BOOT` | 3 |

## Class Check Summary (`CLASS.md`)

All 3 functions (`acpi_tb_validate_rsdp`, `acpi_find_root_pointer`, `acpi_tb_scan_memory_for_rsdp`) are `__init` functions compiled into `drivers/acpi/tables/tbxfroot.init.o` (`xen/drivers/acpi/tables/Makefile:5`), reached only during legacy-BIOS host boot via `acpi_os_get_root_pointer()` (`xen/drivers/acpi/osl.c:68`) from `acpi_initialize_tables()` and `dom0_construct_pvh()`, and zeroed/unmapped/freed in `init_done()` (`xen/arch/x86/setup.c:832-872`) before any untrusted domain exists. All 3 remain `BOOT` (`0` class changes).

## Leads (`FINDINGS.md`)

| Lead ID | Location | Category | Defect | Trigger (Qubes defaults) | Summary |
|---|---|---|---|---|---|
| `X44-0374-01` | `xen/drivers/acpi/tables/tbxfroot.c:245` | `code-note` | `low` | `low` | `acpi_tb_scan_memory_for_rsdp()` steps by 16 up to `start_address + length` without checking that 20 (`ACPI_RSDP_CHECKSUM_LENGTH`) or 36 (`ACPI_RSDP_XCHECKSUM_LENGTH`) bytes remain, reading 4 to 20 bytes past `end_address` when `"RSD PTR "` appears at `end_address - 16` or `end_address - 32` |

## Gate Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0374 LEDGER.tsv`: `OK X44-0374 rows=3` (exit `0`), verified both on `aws2` and on `aws` (`/srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/ledger_check.py`).
- `FINDINGS.md` `## LEAD` header verified against `wave_status.py` `LEAD_RE`.

## Model Record (from session transcript)

- **Finding & initial verification** (reading xenwave docs and `tbxfroot.c:1-272`, tracing callers/callees via `xenidx.py` and full-tree grep, verifying `osl.c` / `lib.c` / `x86_64.S` `l1_directmap` / `setup.c` `init_done()`, checking `r43`, upstream `QubesOS/xen`, `xsa-history.tsv`, and `/srv/qubes-lab/tracker`): `ai-gateway/gemini/gemini-4-neon` (`xhigh`, configured model in `lane.conf`, first 14 assistant turns in `PI_SESSION_FILE`).
- **Peer scan verification, ledger validation, and internal lane deliverables** (comparing `mpparse.c` / `dmi_scan.c` scan bounds, upstream `git log -L` check, appending `LEDGER.tsv` and `LEDGER.times`, running `ledger_check.py`, and writing `FINDINGS.md`, `CLASS.md`, `SUMMARY.md`, and `STATUS`): `ai-gateway/gemini/gemini-4-carbon` (`high`, retry fallback after `ai-gateway/gemini/gemini-4-neon` failed mid-session).
- No submitted fix code, patches, or public/user-facing prose were written.
