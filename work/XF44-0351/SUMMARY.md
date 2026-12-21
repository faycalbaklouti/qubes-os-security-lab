# Summary - XF44-0351 (Chunk X44-0351)

- **Chunk:** `X44-0351` (`tree r44`, Xen 4.22.0 + `qubes-vmm-xen` `main` `9b0525df4bcc`, initial class `BOOT`)
- **Files reviewed in full (255 lines):**
  - `xen/common/efi/ebmalloc.c:1-74` (3 functions + static buffer/counter definitions and ARM/x86 `#ifdef` macros)
  - `xen/common/efi/efi.h:1-79` (1 `static inline` function + `struct efi_pci_rom` and extern/prototype declarations; Qubes patch `0618-Validate-EFI-memory-descriptors.patch`)
  - `xen/common/efi/pe.c:1-102` (2 functions + `PE_HEADER_MACHINE` `#if` guards)

## Counts

| Metric | Count |
|---|---:|
| Functions reviewed | 6 |
| `clean` | 0 |
| `lead` (all `code-note`, 0 security) | 2 |
| `unreachable` | 4 |
| `not-built` | 0 |
| Class changes (`BOOT` -> `D0`) | 2 |
| Class changes (`-> G`) | 0 |
| Functions remaining `BOOT` | 4 |

## Class Check Summary

- **0 functions moved to `G`:** No HVM/PVH qube, PV64 stub domain, or PCI-passthrough driver domain can reach any function in this chunk under Qubes OS defaults (`# CONFIG_XSM is not set`, `# CONFIG_PV32 is not set`, `CONFIG_TBOOT=y`, `XEN_BUILD_EFI=y`), directly or via data dom0 or the toolstack passes on.
- **2 functions moved `BOOT` -> `D0` (`CLASS.md`):**
  - `efi_boot_mem_unused` (`xen/common/efi/ebmalloc.c:40-53`): called post-boot by `tboot_shutdown(TB_SHUTDOWN_S3)` (`xen/arch/x86/tboot.c:340`) via dom0-only `do_platform_op(XENPF_enter_acpi_sleep)` (`xsm_platform_op(XSM_PRIV)`).
  - `efi_memory_descriptor_len` (`xen/common/efi/efi.h:59-77`): called post-boot by `efi_get_info(XEN_FW_EFI_MEM_INFO)` (`xen/common/efi/runtime.c:269`, class `D0`) via dom0-only `do_platform_op(XENPF_firmware_info)` (`xsm_platform_op(XSM_PRIV)`).
- **4 functions remain `BOOT`:** `ebmalloc`, `free_ebmalloc_unused_mem`, `pe_name_compare`, `pe_find_section` (all `__init`, freed before dom0 or any guest runs).

## Leads (`FINDINGS.md`)

| Lead ID | Location | Category | Defect | Trigger (Qubes defaults) | Summary |
|---|---|---|---|---|---|
| `X44-0351-01` | `xen/common/efi/ebmalloc.c:32` | `code-note` | `low` | `low` | 64-bit unsigned wraparound in `ROUNDUP(size, sizeof(void *))` and `ebmalloc_allocated += ...` bypasses `sizeof(ebmalloc_mem)` check |
| `X44-0351-02` | `xen/common/efi/pe.c:93` | `code-note` | `medium` | `low` | 32-bit unsigned overflow in `sect->virtual_size + sect->rva` bypasses `image_size` bounds check and returns OOB pointer/size to `read_section()` |

## Gate Verification

- `ledger_check.py X44-0351 LEDGER.tsv`: `OK X44-0351 rows=6` (exit `0`).
- `wave_status.py` `LEAD_RE` verified against both `## LEAD` lines in `FINDINGS.md`.

## Model Record

- **Source review, class verification, duplicate/variant search, and deliverables (`LEDGER.tsv`, `LEDGER.times`, `CLASS.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`):** `ai-gateway/gemini/gemini-4-neon` (`xhigh`, from `lane.conf` and `out.jsonl`; 100% of assistant messages ran on `ai-gateway/gemini/gemini-4-neon`, zero refusal fallbacks). No fix code or public prose was written.
