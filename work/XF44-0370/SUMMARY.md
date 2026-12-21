# Summary - XF44-0370

## Scope

- **Chunk:** `X44-0370`
- **Tree:** `r44` (Xen 4.22.0 + `qubes-vmm-xen` `main` queue; no Qubes patches touch these three files; compared against `r43` where `apei-internal.h` and `apei-io.c` are byte-identical and `apei-base.c` differs only in `#include` sorting, and against newest upstream `/srv/qubes-lab/repos/xen` `HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`, `4.23-dev-636-g119f9b8f47`, where all three files are byte-identical to `r44`)
- **Files:** `xen/drivers/acpi/apei/apei-base.c:1-282` (14 functions), `xen/drivers/acpi/apei/apei-internal.h:1-84` (4 functions), `xen/drivers/acpi/apei/apei-io.c:1-326` (12 functions); total 692 lines, 30 functions (`29` `built=yes`, `1` `built=no`)
- **Initial class:** `BOOT`
- **Final class:** `0` functions moved to `G`; `19` functions moved `BOOT -> D0` (runtime fatal hardware MCE panic path via `x86_mcinfo_dump` -> `apei_write_mce` -> `erst_write` -> `__erst_write_to_storage(0)`); `1` function moved `BOOT -> NB` (`apei_exec_run_optional`, `built=no`); `10` functions remain `BOOT` (`__init`, `erst_init()` boot path only)

## Counts

- **Total functions:** 30
- **clean:** 0
- **lead:** 5 functions (4 distinct `code-note` leads; `X44-0370-01` covers both `apei_read_mem` and `apei_write_mem`)
- **unreachable:** 24 functions (15 `BOOT -> D0` firmware/fatal-MCE only, 9 `BOOT` boot-only)
- **not-built:** 1 function (`apei_exec_run_optional`, `BOOT -> NB`)
- **Leads filed:** 4 (0 security, 4 non-security memory-safety `code-note`)
  - `X44-0370-01`: `defect: medium`, `trigger under Qubes defaults: low`, `confidence: high`
  - `X44-0370-02`: `defect: medium`, `trigger under Qubes defaults: low`, `confidence: high`
  - `X44-0370-03`: `defect: low`, `trigger under Qubes defaults: low`, `confidence: high`
  - `X44-0370-04`: `defect: low`, `trigger under Qubes defaults: low`, `confidence: high`
- **Class changes:** 20 (`0` to `G`, `19` `BOOT -> D0`, `1` `BOOT -> NB`)

## Gate Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0370 LEDGER.tsv`: `OK X44-0370 rows=30` (exit code 0)
- `LEDGER.times`: 30 UTC-timestamped rows matching all 30 functions in source order
- `FINDINGS.md`: all 4 `## LEAD` headers verified against `wave_status.py`'s `LEAD_RE` (`^## LEAD (\S+) \| ([^|:\s]+):(\d+) \|`)

## Findings Overview

No function in `X44-0370` is reachable from an untrusted guest (HVM/PVH qube, PV64 stub domain, or PCI-passthrough driver domain). The sole external caller is `xen/drivers/acpi/apei/erst.c`, entered only at boot (`__start_xen()` -> `acpi_boot_init()` -> `erst_init()`) and at runtime during fatal hardware Machine Check panic logging (`mc_panic()` / `mce_delayed_action(MCER_RESET)` -> `x86_mcinfo_dump()` -> `x86_mcinfo_apei_save()` -> `apei_write_mce()` -> `erst_write()` -> `__erst_write_to_storage(0)`). `do_mca()` is gated by `xsm_do_mca(XSM_PRIV)` (dom0 only under Qubes' default `# CONFIG_XSM is not set`), and all non-write ERST APIs are compiled out by `NDEBUG` (`# CONFIG_DEBUG is not set`).

Four non-security memory-safety defects (`code-note`) were identified, all present in `r44`, `r43`, and upstream `4.23-dev`:

1. **`X44-0370-01` (`xen/drivers/acpi/apei/apei-io.c:235`, `apei_read_mem` and `apei_write_mem`):** Both pass `width` in bits (`8`/`16`/`32`/`64`) instead of `width / 8` bytes to `__apei_ioremap_fast()` and dereference the returned `addr` without checking for `NULL`, causing a deterministic hypervisor NULL pointer dereference (`#PF` at VA `0x0`) even on ACPI-spec-compliant firmware ERST tables whenever a `SYSTEM_MEMORY` GAR lies in the last `width - width/8` bytes of a 4 KiB page (or for any unmapped `SYSTEM_MEMORY` GAR).
2. **`X44-0370-02` (`xen/drivers/acpi/apei/apei-io.c:83`, `apei_range_map`):** Truncates the 64-bit unsigned page count to signed 32-bit `int pg` (and underflows on page-aligned `size == 0`) before checking `apei_range_nr + pg > FIX_APEI_RANGE_MAX`, allowing malformed firmware `erst_erange` values (`size == 0` or `>= 8 TiB`) to bypass the 64-page fixmap limit, return out-of-bounds virtual addresses (e.g., `FIX_TBOOT_MAP_ADDRESS` or past `FIXADDR_TOP`), or map fewer pages than `map->size`.
3. **`X44-0370-03` (`xen/drivers/acpi/apei/apei-io.c:57`, `__apei_find_iomap`):** Evaluates `map->paddr + map->size >= paddr + size` without checking 64-bit unsigned addition wraparound, so a wrapping firmware `(paddr, size)` falsely matches an unrelated lower mapping and causes `__apei_ioremap_fast()` to return a wild out-of-bounds virtual pointer `map->vaddr + (paddr - map->paddr)`.
4. **`X44-0370-04` (`xen/drivers/acpi/apei/apei-base.c:57`, `apei_exec_ctx_init`):** Initializes only the table pointers/counts and leaves `value`, `var1`, `var2`, `src_base`, and `dst_base` uninitialized on stack-allocated `struct apei_exec_context` variables in `erst_get_erange()` and `__erst_write_to_storage()`, allowing an incomplete firmware ERST action sequence to read uninitialized hypervisor stack memory.

Additional non-memory-safety notes (not filed as leads): `apei_check_gar()` permits `bit_width == 64` for `ACPI_ADR_SPACE_SYSTEM_IO`, which triggers `BUG()` in `acpi_os_read_port()` / `acpi_os_write_port()` (`xen/drivers/acpi/osl.c:121,136`); `__apei_exec_{read,write}_register()` do not validate `bit_offset < 64` (shift UB on malformed firmware); and `apei_post_unmap()` does not clear fixmap entries or decrement `apei_range_nr` on boot init failure.

## Model Record

From the session transcript (`/root/.omo/agent/sessions/--srv-lanes-XF44-0370--/2026-12-21T07-58-28-428Z_01a2979b-ee4b-742d-b5ab-485c9505a4ba.jsonl`):

- **Input/scope inspection and caller/XSM tracing:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Class verification and exhaustive audit of all 30 functions:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Upstream (`4.23-dev`), `r43`, `xsa-history.tsv`, tracker, and `xenidx.py` duplicate/variant checks:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Ledger (`LEDGER.tsv`, `LEDGER.times`), deliverables (`CLASS.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`), and `ledger_check.py` verification:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Refusal fallbacks:** none
