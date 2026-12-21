# Summary - XF44-0330 (Chunk X44-0330)

- **Chunk:** `X44-0330` (`tree r44`, `class BOOT`, 1,014 lines, 27 functions across `xen/arch/x86/efi/efi-boot.h:1-930`, `xen/arch/x86/efi/mbi2.c:1-66`, `xen/arch/x86/efi/relocs-dummy.S:1-10`, `xen/arch/x86/efi/relocs-empty.S:1-8`)
- **Qubes patches in r44:** `0200-EFI-early-Add-noexit-to-inhibit-calling-ExitBootServ.patch` (`efi-boot.h:918`) and `0618-Validate-EFI-memory-descriptors.patch` (`efi-boot.h:162,165-166`).
- **Upstream comparison (`ssh aws /srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** Upstream differs from `r44` on `efi-boot.h` by commits `a6bc1a68b0` (fixes `edd_put_string` — `LEAD X44-0330-01`), `f19e7f471e` (guards `efi_arch_handle_module` against >= 4 GiB `mod_end` truncation), and `b90dee291e` (`efi_arch_post_exit_boot` RIP-relative jump), and on `mbi2.c` by `04d4312440` (MISRA rule 18.2 `unsigned long mbi_raw`). `LEAD X44-0330-02` (`efi_arch_edd` `u8 boot_edd_info_nr` wraparound OOB write) remains unfixed in upstream `HEAD`, `r44`, and `r43`.
- **XSA history:** `xsa-history.tsv` lists 0 historical XSAs for all four files in this chunk.

## Counts

- **Total functions:** 27 (26 in `xen/arch/x86/efi/efi-boot.h`, 1 in `xen/arch/x86/efi/mbi2.c`, 0 in `xen/arch/x86/efi/relocs-dummy.S`, 0 in `xen/arch/x86/efi/relocs-empty.S`)
- **clean:** 0
- **lead:** 2 (both `code-note`, boot/firmware-only memory-safety defects; 0 guest-reachable security leads)
  - `LEAD X44-0330-01`: `xen/arch/x86/efi/efi-boot.h:33` (`edd_put_string`) — `code-note`, `defect: low`, `trigger under Qubes defaults: low` (fixed upstream in `a6bc1a68b0`)
  - `LEAD X44-0330-02`: `xen/arch/x86/efi/efi-boot.h:387` (`efi_arch_edd`) — `code-note`, `defect: medium`, `trigger under Qubes defaults: low` (unfixed in `r43`, `r44`, and upstream `HEAD`)
- **unreachable:** 25
- **not-built:** 0
- **Class changes:** 0 (all 27 functions and both `.S` files verified `BOOT`)

## Gate check

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0330 LEDGER.tsv` -> `OK X44-0330 rows=27` (exit 0)

## Model record (from session transcript)

- **Class check, source review, variant checks, ledger, findings, class report, and summary:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`); 100% of assistant turns in `/root/.omo/agent/sessions/--srv-lanes-XF44-0330--/2026-12-21T07-22-53-278Z_01a2977b-59de-7087-9209-ed94f71ac8f4.jsonl` ran on this model with no refusal fallbacks.
