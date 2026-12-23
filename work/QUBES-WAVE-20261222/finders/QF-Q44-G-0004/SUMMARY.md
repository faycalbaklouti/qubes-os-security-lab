# Audit Summary: Q44-G-0004 (`qubes-gui-daemon/common/list.c:1-68`)

- **Chunk:** `Q44-G-0004` (`r44`, class `G`, 68 lines, `qubes-gui-daemon/common/list.c:1-68`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0004 LEDGER.tsv` -> `OK Q44-G-0004 rows=4`

## Function Verdict Counts (`LEDGER.tsv`)
- **Total functions:** 4
- **clean:** 2 (`list_new`, `list_remove`)
- **lead:** 2 (`list_lookup`, `list_insert`)
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md`)
- **High:** 0
- **Medium:** 1
  - `LEAD Q44-G-0004-01` (`qubes-gui-daemon/common/list.c:37`, covering `list_lookup` and `list_insert`): Unbounded O(N) linked list enables guest-driven dom0/GuiVM CPU amplification (`O(N^2)` creation + O(N) per 28-byte unmapped `MSG_SHMIMAGE`) and unbounded shared dom0 `Xorg` window/property allocation (present in both `r44` and `r43`; `windows_count` was removed in 4.1.20 despite stale `guid.conf:67`).
- **Low:** 0
