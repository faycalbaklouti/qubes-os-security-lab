# Audit Summary — `Q44-G-0065`

- **Chunk:** `Q44-G-0065` (`tree: r44`, `class: G`, `551` lines)
- **File:** `qubes-linux-utils/not-script/not-script.c:1-551` (installed as `/etc/xen/scripts/qubes-block`)
- **Comparison tree (`r43`):** Identical to `r44` (`diff -u` empty)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger verification:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0065 LEDGER.tsv` -> `OK Q44-G-0065 rows=9` (exit `0`)

## Function Counts

| Category | Count |
|---|---|
| Total functions | 9 |
| `clean` | 9 |
| `lead` | 0 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

- **High:** 0
- **Medium:** 0
- **Low:** 0

## Summary

All 9 functions in `qubes-linux-utils/not-script/not-script.c` (`open_file`, `open_loop_dev`, `setup_loop`, `process_blk_dev`, `redirect_stderr`, `strict_strtoul_hex`, `get_opened`, `remove_device`, `main`) were inspected sequentially in <=200-line blocks and re-swept across all 9 security bug classes. `/etc/xen/scripts/qubes-block` executes as `root` in `dom0` (via `libxl`) or inside a block backend domain (via `xl devd`) and reads only backend-owned XenStore keys under `$XENBUS_PATH` where frontend guests have `XS_PERM_READ` only. All buffer sizes, integer parsers, device-mapper sysfs checks, loop-device `O_EXCL`/`BLKGETDISKSEQ` checks, read-only flags, and atomic XenStore transactions fail closed cleanly. No cross-boundary security leads were found under the Qubes OS threat model; minor non-security/intra-VM code-quality nits are documented in `CHECKLIST.md`.
