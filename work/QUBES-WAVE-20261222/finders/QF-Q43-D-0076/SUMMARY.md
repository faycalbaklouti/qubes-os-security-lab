# Audit Summary — Chunk Q43-D-0076

- **Chunk:** `Q43-D-0076` (tree `r43`, class `R43D`, 490 lines across 3 files)
- **Files audited:**
  - `qubes-core-admin/qubes/tools/qmemmand.py:1-336` (8 functions)
  - `qubes-core-admin/qubes/tools/qubes_create.py:1-52` (1 function)
  - `qubes-core-admin/qubes/tools/qubesd.py:1-102` (2 functions)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`PI_REASONING_LEVEL=xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0076 LEDGER.tsv` -> `OK Q43-D-0076 rows=11` (exit `0`)

## Function Verdict Counts

- **Total functions:** 11
- **clean:** 9
- **lead:** 2
- **unreachable:** 0
- **not-built:** 0

## Leads by Confidence

### High (0)
- None

### Medium (2)
- `LEAD Q43-D-0076-01` | `qubes-core-admin/qubes/tools/qmemmand.py:144` | Unthrottled guest `memory/meminfo` watch loop (`XSWatcher.meminfo_changed` + `XSWatcher.watch_loop`) allows `GLOBAL_LOCK` starvation, VM-start DoS, and watch-queue backlog (new; also present in `r44`).
- `LEAD Q43-D-0076-02` | `qubes-core-admin/qubes/tools/qmemmand.py:163` | Bare `except:` in `XSWatcher.meminfo_changed` retains poisoned `dom.mem_used` and floods dom0 syslog at `ERROR` level (core `OverflowError` freeze previously tracked in `ADV:06` and still unfixed in `r43`/`r44`; unthrottled `ERROR`-level `/dev/log` traceback flood and missing `dom.mem_used` rollback in `qmemmand.py` are new aspects).

### Low (0)
- None
