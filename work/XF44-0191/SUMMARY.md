# Summary — XF44-0191 (`X44-0191`)

- **Chunk:** `X44-0191` | Tree: `r44` | Class: `G` | File: `xen/common/rwlock.c:1-167` (167 lines, 4 functions)
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0191 LEDGER.tsv` -> `OK X44-0191 rows=4`

## Counts

| Metric | Count |
|---|---:|
| functions | 4 |
| clean | 4 |
| lead | 0 |
| unreachable | 0 |
| not-built | 0 |

## Leads by confidence

None (0 leads).

## `scope.tsv` check

- Class `G` is accurate: all four functions are reachable by untrusted HVM/PVH qubes, PV stub domains, and driver domains under Qubes defaults via contended rwlocks and `percpu_write_lock` (`grant_table.c`, `mm-locks.h`).
- The generic G10 note in `scope.tsv` mentions RCU, timers, and console output that live in other files; `xen/common/rwlock.c` itself contains only rwlock slowpaths and `_percpu_write_lock`, and receives no guest-controlled data values.

## Model record

From session transcript (`PI_SESSION_FILE`, no refusal fallbacks occurred):

| Step | Model |
|---|---|
| Source review & caller/input tracing (`LEDGER.tsv`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Bug-class pass & XSA-453 / `r43` / upstream check (`CHECKLIST.md`, `FINDINGS.md`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Ledger verification & summary (`SUMMARY.md`, `STATUS`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
