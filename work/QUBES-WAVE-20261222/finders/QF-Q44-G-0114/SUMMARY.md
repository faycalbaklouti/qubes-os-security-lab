# Audit Summary — Chunk Q44-G-0114

- **Chunk:** `Q44-G-0114` (`r44`, class `G`, 419 lines across 4 files in `qubes-core-admin/qubes/qmemman/`: `__init__.py:1-19`, `algo.py:1-295`, `client.py:1-55`, `domainstate.py:1-50`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Ledger Counts (`LEDGER.tsv`)
- **Total functions:** 19
- **clean:** 14
- **lead:** 5 (`sanitize_and_parse_meminfo`, `refresh_meminfo_for_domain`, `pref_mem`, `balloon`, `balance_when_low_on_mem`)
- **unreachable:** 0
- **not-built:** 0
- **Mechanical gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0114 LEDGER.tsv` -> `OK Q44-G-0114 rows=19` (exit 0)

## Leads Grouped by Confidence (`FINDINGS.md` — 3 distinct leads)

### High confidence (2)
1. **LEAD Q44-G-0114-01** (`qubes-core-admin/qubes/qmemman/algo.py:37`, spanning `sanitize_and_parse_meminfo`, `refresh_meminfo_for_domain`, and `pref_mem`): Unbounded guest XenStore `memory/meminfo` (`>= 306` ASCII digits, well inside the 2048-byte XenStore entry limit) poisons `dom.mem_used` and triggers unhandled `OverflowError: int too large to convert to float` on `dom.mem_used * CACHE_FACTOR` (`algo.py:56`), persistently halting `qmemmand` balancing and new VM launches (`do_balloon`) across dom0. **Duplicate status:** already reported in tracker (`ADV:06`), still unfixed upstream in both `r43` and `r44`. Cross-repo variant: `qubes/app.py:564-583` (`query_xs_memory`) also parses `meminfo`/`swapinfo` without an upper bound (integer-only in `qubes-core-admin`, no float overflow).
2. **LEAD Q44-G-0114-02** (`qubes-core-admin/qubes/qmemman/algo.py:204`, `balance_when_low_on_mem`): Inverted sign `squeezed_mem -= avail` instead of `squeezed_mem += avail` causes positive donor surplus (`>= 10 MiB`) to drive `squeezed_mem < 0` and drop all `acceptors_rq`. Because `SystemState.do_balance` (`systemstate.py:581-619`) only triggers `debug_stuck_balance()` and sets `dom.no_progress = True` when waiting on an acceptor request, a non-cooperating guest can craft its `meminfo` under memory pressure to permanently evade `no_progress` eviction and starve dom0 and peer qubes of free Xen memory. **Duplicate status:** new (present identically in both `r43` and `r44`).

### Medium confidence (1)
3. **LEAD Q44-G-0114-03** (`qubes-core-admin/qubes/qmemman/algo.py:104`, `balloon`): Applying `REQ_SAFETY_NET_FACTOR = 1.05` without flooring `mem_target` allows `mem_target` to drop far below `MIN_PREFMEM` (e.g., `10 MiB` on a default `4000 MiB` idle donor, causing `SystemState.mem_set` to write negative `"-6144"` to XenStore `target`) or become negative itself (`-40 MiB` on a `5000 MiB` idle donor, causing `xc.domain_setmaxmem` to fail silently and storing negative `dom.last_target`). A compromised guest can inflate its own `meminfo` to `mem_max` to push `scale` toward `1.0` during a concurrent large-memory VM launch (`>= ~3.6 GiB`). **Duplicate status:** new (present identically in both `r43` and `r44`).

### Low confidence (0)
- None.
