# Audit Summary: Q44-G-0067

- **Chunk:** `Q44-G-0067` (`r44`, class `G`, 698 lines across 7 files in `qubes-linux-utils/qrexec-lib`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0067 LEDGER.tsv` -> `OK Q44-G-0067 rows=25` (exit `0`)

## Function Verdict Counts
- **Total functions:** 25
- **clean:** 24
- **lead:** 1
- **unreachable:** 0
- **not-built:** 0

## Leads by Confidence

### High (0)
- None.

### Medium (1)
- `LEAD Q44-G-0067-01` | `qubes-linux-utils/qrexec-lib/pack.c:55` (`sanitize_remote_filename`): Allows `<`, `>`, `&`, and `'` from an untrusted destination qube's `last_filename` into error dialogs rendered by `zenity --text` (without `--no-markup`) and `kdialog --sorry` in dom0 (`qfile-dom0-agent`) and higher-trust sending VMs (`qfile-agent` / `gui-fatal.c`). Present identically in `r43`; previously noted as low-severity non-QSB in internal tracker patches for `zenity` only (unmerged upstream in `r44`/`r43`, and still unaddressed in `pack.c` and for `kdialog`).

### Low (0)
- None.

## Notes
- Non-security functional issue `R6` (`pack.c:107-109,135-137`, `FILECOPY_SKIPPED` masking checksum mismatch text while still exiting `1`) was observed and cross-checked against `AUDIT:upstream-delta-2026-12-22`; not classified as a security lead.
- All remaining 24 functions across `copy-file.c`, `crc32.c`, `crc32.h`, `ioall.c`, `ioall.h`, `libqubes-rpc-filecopy.h`, and `pack.c` passed line-by-line review and the bug-class sweep (`CHECKLIST.md`).
