# Summary — XF44-0332 (Chunk X44-0332)

## Scope

- Chunk: `X44-0332` (tree `r44`, Xen 4.22.0 + qubes-vmm-xen `main` queue, class `BOOT`, 1,420 lines, 25 functions)
- File: `xen/arch/x86/hvm/dom0_build.c:1-1420` (PVH dom0 builder)

## Counts

| Metric | Count |
|---|---:|
| Functions reviewed | 25 |
| `unreachable` | 24 |
| `lead` (boot/firmware-only `code-note`) | 1 |
| `clean` | 0 |
| `not-built` | 0 |
| Guest-reachable security leads | 0 |
| Class changes (`BOOT` -> other) | 0 |

## Class Check

All 25 functions remain class `BOOT`. All 25 functions are `__init` (24 `static __init`, 1 `int __init dom0_construct_pvh`), and all three file-scope variables are `static __initdata`. `dom0_construct_pvh()` has a single caller (`construct_dom0` <- `create_dom0` <- `__start_xen`), executes only when `opt_dom0_pvh` is enabled via `dom0=pvh` (off by default on Qubes OS, where `CONFIG_PV=y` boots dom0 as PV), consumes only firmware tables and trusted bootloader dom0 modules, and is zeroed and unmapped by `init_done()` (`xen/arch/x86/setup.c:832-875`) before dom0 or any guest domain runs.

## Leads

| Lead ID | Location | Classification | Defect | Trigger under Qubes defaults | Summary |
|---|---|---|---|---|---|
| `X44-0332-01` | `xen/arch/x86/hvm/dom0_build.c:882` | `code-note` | low | low | Missing `BAD_MADT_ENTRY(intr, end)` bounds check in `acpi_set_intr_ovr()` allows up to 7-byte out-of-bounds read past `table_end` on a truncated firmware MADT interrupt-override subtable (reached with `dom0=pvh` plus `noapic`/`acpi=noirq` or >256 overrides; still present in upstream HEAD `119f9b8f47` and `r43`) |

Three non-memory-safety boot-only bugs were also documented in `FINDINGS.md` and `LEDGER.tsv` without filing leads: `pvh_add_mem_range()` `:231` E820 merge truncation (already fixed upstream in `5dbe9edbbffc`), `pvh_steal_ram()` `:203` unsigned underflow (corrupts E820 size and fails cleanly in `hvm_copy_to_guest_phys()`), and `find_kernel_memory()` `:596` 32-bit `parms->phys_max + 1` wraparound skipping RAM regions crossing 4 GB.

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0332 LEDGER.tsv`: `OK X44-0332 rows=25`
- XSA history check (`xsa-history.tsv`): only `XSA-378` (`6b4f6a31ace1(+4)`) applies to `xen/arch/x86/hvm/dom0_build.c`; low-1MB p2m/MMIO deduplication in `pvh_populate_p2m()` (`:454-475`) and `pvh_setup_acpi()` (`:1224-1231`) is complete in `r44`.

## Model Record

- Session model (verified from transcript `PI_SESSION_FILE`): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`) — used for all steps (class check, full source audit, upstream/XSA/variant checks, ledger and deliverable generation). Zero refusal fallbacks occurred.
