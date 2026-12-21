# Summary for XF44-0349 (`X44-0349`)

- **Chunk:** `X44-0349` | tree `r44` | class `BOOT` | `xen/common/efi/boot.c:1-1428` | 41 functions (all `built=yes`)
- **Verdict counts (`LEDGER.tsv`):**
  - Total functions: 41
  - `unreachable`: 38 (boot only)
  - `lead`: 3 (all `code-note`, boot only; 0 security leads)
  - `clean`: 0
  - `not-built`: 0
- **Class changes (`CLASS.md`):** 0 (all 41 functions verified as `BOOT`)
- **Leads (`FINDINGS.md`):**
  - `X44-0349-01` (`xen/common/efi/boot.c:364`, `code-note`, `defect: medium`, `trigger under Qubes defaults: low`): `get_argv()` omits `size -= *offset` on pass 2 for `EFI_LOAD_OPTION`, allowing OOB reads past `LoadOptions` and potential `argv[]` overflow when `OptionalData` is not NUL-terminated (present in `r44`, `r43`, and `dev-qubes` HEAD).
  - `X44-0349-02` (`xen/common/efi/boot.c:517`, `code-note`, `defect: medium`, `trigger under Qubes defaults: low`): `get_parent_handle()` unsigned underflow in `DevicePathNodeLength(dp) - sizeof(*dp) + sizeof(*buffer)` wraps to `0` or `1` for node length 2 or 3, bypassing `BUFFERSIZE` before `memcpy()` (present in `r44`, `r43`, and `dev-qubes` HEAD).
  - `X44-0349-03` (`xen/common/efi/boot.c:933`, `code-note`, `defect: medium`, `trigger under Qubes defaults: low`): `read_section()` passes uninitialized `addr` to `AllocatePages(AllocateMaxAddress, ..., &addr)` (present in `r44`, absent in `r43`, fixed upstream in `dev-qubes` commit `cf76c4b8c79f`).
- **Verification:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0349 LEDGER.tsv` passed (`OK X44-0349 rows=41`).
- **Model used (from transcript `out.jsonl`):** `ai-gateway/gemini/gemini-4-neon` (configured in `lane.conf` as `ai-gateway/gemini/gemini-4-neon xhigh`) for all steps (source review, class verification, ledger, findings, and summary).
