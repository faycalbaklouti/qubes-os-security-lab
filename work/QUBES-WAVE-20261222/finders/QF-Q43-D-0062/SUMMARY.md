# Summary: Q43-D-0062

- **Chunk:** `Q43-D-0062` (tree `r43`, class `R43D`, 390 lines)
- **Files:**
  - `qubes-core-admin/qubes/qmemman/algo.py:1-293`
  - `qubes-core-admin/qubes/qmemman/client.py:1-49`
  - `qubes-core-admin/qubes/qmemman/domainstate.py:1-48`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`reasoning: xhigh`)

## Function Counts
- Total functions: **16**
- `clean`: **11**
- `lead`: **5** (corresponding to **3** distinct defect leads: `sanitize_and_parse_meminfo`, `refresh_meminfo_for_domain`, and `pref_mem` form `Q43-D-0062-01`; `balance_when_low_on_mem` is `Q43-D-0062-02`; `balloon` is `Q43-D-0062-03`)
- `unreachable`: **0**
- `not-built`: **0**

## Leads Grouped by Confidence

### High confidence (2)
1. **LEAD Q43-D-0062-01** (`qubes-core-admin/qubes/qmemman/algo.py:42`, also `47-51`, `56`) — Unbounded guest XenStore `memory/meminfo` triggers persistent `OverflowError` DoS in `qmemmand` (and `QubesVM.get_pref_mem`). *Status:* Already tracked in `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion` (local patch only); still unfixed in upstream `r43` and `r44`.
2. **LEAD Q43-D-0062-02** (`qubes-core-admin/qubes/qmemman/algo.py:202`) — Inverted sign (`squeezed_mem -= avail` instead of `+= avail`) in `balance_when_low_on_mem()` starves acceptors (including dom0) and prevents `debug_stuck_balance()` from flagging a non-complying donor as `no_progress`. *Status:* **New**; present in both `r43` and `r44`.

### Medium confidence (1)
3. **LEAD Q43-D-0062-03** (`qubes-core-admin/qubes/qmemman/algo.py:99`) — `balloon()` lacks a lower-bound clamp after multiplying by `REQ_SAFETY_NET_FACTOR` (`1.05`), allowing donor targets to drop far below `MIN_PREFMEM` (e.g., 10 MiB -> `-6144` KiB in XenStore `memory/target` for a 4000 MiB default AppVM) or go negative (`mem_actual >= 21 * pref_mem`) during tight-memory VM startup. *Status:* **New**; present in both `r43` and `r44`.

### Low confidence (0)
- None.
