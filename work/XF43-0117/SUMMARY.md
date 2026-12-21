# Summary - Lane XF43-0117 (Chunk X43-0117)

## Scope

- **Chunk:** `X43-0117` | **Tree:** `r43` (Xen 4.19.6 + Qubes `release4.3` rel 9) | **Initial class:** `BOOT`
- **Files reviewed in full (230 lines, 3 compiled functions):**
  - `xen/common/efi/efi.h:1-74` (1 `static inline` function `efi_memory_descriptor_len`, added by Qubes patch `0620-Validate-EFI-memory-descriptors.patch`, plus `struct efi_pci_rom` and declarations)
  - `xen/common/efi/pe.c:1-156` (2 `__init` functions `pe_name_compare` and `pe_find_section`, plus local PE/COFF header struct definitions)

## Counts

| Metric | Count |
|---|---:|
| Functions in chunk | 3 |
| `unreachable` | 2 |
| `lead` (`code-note`, non-security) | 1 |
| `lead` (security / guest-reachable) | 0 |
| `clean` | 0 |
| `not-built` | 0 |
| Class changes (`BOOT` -> `D0`) | 1 |
| Class changes (`BOOT` -> `G`) | 0 |

## Class Check Result

- **Moved `BOOT` -> `D0` (1):** `efi_memory_descriptor_len` (`xen/common/efi/efi.h:56-74`), called post-boot by `efi_get_info(XEN_FW_EFI_MEM_INFO)` (`xen/common/efi/runtime.c:268`, class `D0`) and `efi_compat_get_info()` (`xen/common/efi/compat.c:4,30`, class `D0`) via dom0-only `do_platform_op(XENPF_firmware_info)` behind `xsm_platform_op(XSM_PRIV)` (`xen/arch/x86/platform_hypercall.c:229`). Not guest-reachable.
- **Remain `BOOT` (2):** `pe_name_compare` (`xen/common/efi/pe.c:84-103`) and `pe_find_section` (`xen/common/efi/pe.c:105-156`), both `__init` in `pe.init.o`, invoked solely from `efi_start()` -> `read_section()` before `ExitBootServices()`.

## Leads

| Lead ID | Location | Type | Defect | Trigger under Qubes defaults | Summary |
|---|---|---|---|---|---|
| `X43-0117-01` | `xen/common/efi/pe.c:146` | `code-note` | `medium` | `low` | 32-bit unsigned overflow in `sect->VirtualSize + sect->VirtualAddress` bypasses `image_size` bounds check and returns OOB pointer/size to `read_section()` / `pre_parse()` (also present in `r44` and upstream `119f9b8f47`; `r44` counterpart previously logged in `XF44-0351` as `LEAD X44-0351-02`) |

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X43-0117 LEDGER.tsv`: `OK X43-0117 rows=3` (exit 0).
- `FINDINGS.md` lead header verified against `wave_status.py`'s `LEAD_RE`.

## Model Record (from session transcript)

- **Audit, caller tracing, upstream/XSA/variant checks, and lane deliverables:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`, 100% of assistant turns in `/root/.omo/agent/sessions/--srv-lanes-XF43-0117--/2026-12-21T08-16-03-285Z_01a297ac-06d5-7549-b6e5-1322a2ef87b2.jsonl` and `/srv/lanes/XF43-0117/out.jsonl`; no refusal fallback occurred). No submitted code or public prose was written.
