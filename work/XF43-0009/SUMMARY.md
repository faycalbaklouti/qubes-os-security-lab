# Summary — XF43-0009 (`X43-0009`, `xen/common/compat/xenoprof.c:1-42`, tree `r43`)

## Counts

Special 0-function chunk (`xen/common/compat/xenoprof.c` defines 32-bit compat translation macros and includes `../xenoprof.c`).

### Functions (`LEDGER.tsv`, header only)
- functions: 0
- clean: 0
- lead: 0
- unreachable: 0
- not-built: 0

### Macros and directives (`MACROS.tsv`)
- macros/directives reviewed: 20
- clean: 20
- lead: 0

### Leads by confidence (`FINDINGS.md`)
- high: 0
- medium: 0
- low: 0
- total leads: 0

## Key observations

- **`scope.tsv` reachability discrepancy:** `scope.tsv` lists `xen/common/compat/xenoprof.c` as class `G` (guest-reachable via `xenoprof_op`). In `r43`, `xen/include/hypercall-defs.c:269` wires `compat_xenoprof_op` exclusively to `pv32` (`xenoprof_op  compat  do  -  -  -`), and `r43/xen/.config` leaves `CONFIG_PV32` unset (`# CONFIG_PV32 is not set`). Consequently, `call_handlers_pv32` and `do_entry_int82` are not built, `switch_compat()` returns `-EOPNOTSUPP`, `is_pv_32bit_domain()` is constant `false`, PV64 domains call native `do_xenoprof_op`, and HVM/PVH domains receive `-ENOSYS`. Although `xen/common/xenoprof.c:964` compiles `compat/xenoprof.c` under `CONFIG_COMPAT` rather than `CONFIG_PV32`, `compat_xenoprof_op` and `compat_oprof_op_get_buffer` have zero callers in the `r43` build.
- **Clear dom0-only / PV32-only compat bug (non-lead):** `XENOPROF_set_backtrace` (`xen/common/xenoprof.c:89, 930-936`) copies 8-byte `unsigned long backtrace_depth` directly via `copy_from_guest` with no 32-bit `compat_ulong_t` translation in `compat/xenoprof.c` (and overwrites global `backtrace_depth` on partial page fault). Not a security lead under Qubes defaults because it is both unreachable (`CONFIG_PV32=n`) and restricted to `xenoprof_primary_profiler` (`hardware_domain` / dom0, PV64 in Qubes).
- **Other code notes:** `#define xenoprof_counter compat_oprof_counter` (`compat/xenoprof.c:30`) is a dead leftover macro unused in `../xenoprof.c`. `XENOPROF_ibs_counter` lacks a `CHECK_oprof_ibs_counter` macro in `xlat.lst` / `compat/xenoprof.c`, though its six 64-bit fields have identical layout in native and compat (48 bytes).
- **Upstream / `r44`:** All xenoprof files were removed in Xen 4.22 (commit `69e8aaf9cc`, 5 Jan 2026) and are absent from `r44` and `dev-qubes`.

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X43-0009 LEDGER.tsv`: `OK X43-0009 rows=0` (exit 0).
- Regenerated `compat/xenoprof.h`, `compat/.xlat/xenoprof.h`, and `xen/hypercall-defs.h` from `r43` sources and compiled struct layout verification checks for all xenoprof public/compat structs.

## Model record (from session transcript)

- Source review, macro audit, bug-class checklist, duplicate/history checks, and deliverable text: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; no refusal fallback invoked).
- Patches / lab tests: none (source review only).
