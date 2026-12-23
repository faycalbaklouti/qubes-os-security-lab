# Audit Summary — Chunk Q43-D-0022

- **Chunk:** `Q43-D-0022` (`tree r43`, `class R43D`)
- **Files:** `qubes-core-qrexec/libqrexec/log.c:1-97`, `qubes-core-qrexec/libqrexec/open_logger.c:1-38` (135 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Counts

| Category | Count |
| --- | --- |
| Total functions | 5 |
| `clean` | 5 |
| `lead` | 0 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

- **High:** 0
- **Medium:** 0
- **Low:** 0

## Key Notes

- All 5 functions (`log_time`, `qrexec_logv`, `qrexec_log`, `setup_logging`, `open_logger`) were inspected in source order and verified against callers, `r44`, `history.tsv`, `qubes-secpack` (QSB-087, QSB-089), and cross-repo similarity queries (`qubesidx.py`).
- The only differences between `r43` and `r44` in these files are symbolic exit-code constant replacements (`125` -> `QREXEC_EXIT_PROBLEM` at `log.c:88` and `126` -> `QREXEC_EXIT_REQUEST_REFUSED` at `open_logger.c:32`), which have identical numeric values.
- Non-security hygiene notes recorded in `CHECKLIST.md`: error-path `pipes[]`/`buf[2]` leaks on `asprintf`/`fork` failure in `open_logger.c:20-28` occur only inside single-shot per-connection forked child processes (`agent/qrexec-agent-data.c:176,303`), and `log_time()`/`fprintf()` in `qrexec_logv` precede `vfprintf()` without restoring `_errno` before `%m` expansion. Neither creates a cross-boundary security vulnerability.
