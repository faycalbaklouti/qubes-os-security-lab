# Summary for Lane XF43-0115 (Chunk X43-0115)

- Chunk: `X43-0115` | tree `r43` (Xen 4.19.6 + Qubes `release4.3` rel 9) | class `BOOT` | `xen/common/efi/boot.c:1-1260`
- Qubes patches touching this range: `0200-EFI-early-Add-noexit-to-inhibit-calling-ExitBootServ.patch` (`efi_exit_boot`), `0620-Validate-EFI-memory-descriptors.patch` (`get_esrt_size`)

## Counts

- Total functions reviewed: 37 (`built=yes`: 37)
- Verdicts in `LEDGER.tsv`:
  - `unreachable`: 33
  - `lead`: 4 (`get_argv`, `get_parent_handle`, `get_value`, `efi_exit_boot`)
  - `clean`: 0
  - `not-built`: 0
- Class changes: 0 (all 37 functions confirmed `BOOT`)
- Total leads in `FINDINGS.md`: 5 (all `code-note`, 0 security leads)
  - `LEAD X43-0115-01` (`xen/common/efi/boot.c:329`): `get_argv()` missing `size -= *offset` on pass 2 for `EFI_LOAD_OPTION` — OOB read / potential heap buffer overflow (`defect: medium`, `trigger under Qubes defaults: low`; unfixed in `r44` and upstream `119f9b8f47`).
  - `LEAD X43-0115-02` (`xen/common/efi/boot.c:465`): `get_parent_handle()` unsigned underflow on `DevicePathNodeLength < 4` bypassing `BUFFERSIZE` check into `SIZE_MAX` `memcpy` (`defect: low`, `trigger under Qubes defaults: low`; unfixed in `r44` and upstream `119f9b8f47`).
  - `LEAD X43-0115-03` (`xen/common/efi/boot.c:476`): `get_parent_handle()` fills private `static buffer[512]` without headroom for `efi_start:1398` `wstrcpy(tail, L".cfg")` 2-6 byte OOB write (`defect: low`, `trigger under Qubes defaults: low`; unfixed in `r44` and upstream `119f9b8f47`).
  - `LEAD X43-0115-04` (`xen/common/efi/boot.c:565`): `get_value()` OOB read past `cfg` when config file lacks a trailing newline (`defect: medium`, `trigger under Qubes defaults: low`; fixed upstream in `df75f77092c1` and present in `r44`, missing in `r43`).
  - `LEAD X43-0115-05` (`xen/common/efi/boot.c:1249`): `efi_exit_boot()` calls `printk()` in UEFI physical mode on UEFI stack when `SetVirtualAddressMap()` fails under `CONFIG_EFI_SET_VIRTUAL_ADDRESS_MAP=y` (`defect: medium`, `trigger under Qubes defaults: low`; unfixed in `r44` and upstream `119f9b8f47`).
- Gate verification: `python3 /srv/lanes/xenwave/ledger_check.py X43-0115 LEDGER.tsv` -> `OK X43-0115 rows=37`

## Model Record (from session transcript)

- Session transcript: `/root/.omo/agent/sessions/--srv-lanes-XF43-0115--/2026-12-21T08-10-36-755Z_01a297a7-0b53-74b2-a392-577e2796b6e5.jsonl`
- Model used for all steps (input discovery, class verification, line-by-line review of all 37 functions, upstream/XSA duplicate checks, ledger validation, and report generation): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; no fallback models or subagents used).
