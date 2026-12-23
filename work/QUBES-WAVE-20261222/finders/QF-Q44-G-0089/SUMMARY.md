# Summary — Chunk Q44-G-0089

- **Chunk:** `Q44-G-0089` (`r44`, class `G`, `qubes-core-admin/qubes/app.py:1-889`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, session `01a2a066-d5c2-7b8b-9fc6-ea1efdc64b29`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0089 LEDGER.tsv` -> `OK Q44-G-0089 rows=49`

## Function Counts
- Total functions: `49`
- `clean`: `47`
- `lead`: `2`
- `unreachable`: `0`
- `not-built`: `0`

## Leads by Confidence
- **High (0):** none
- **Medium (1):**
  - `LEAD Q44-G-0089-01` (`qubes-core-admin/qubes/app.py:581`, `QubesHost.get_vm_stats.query_xs_memory`): Unbounded guest-controlled XenStore `memory/meminfo` and `memory/swapinfo` integers parsed without a digit-length/range cap and broadcast via `admin.vm.Stats` (`guest -> dom0/GuiVM`; r44-only, previously noted in `EXP-U36/finding-05/patch/PATCH-SPEC.md:11`, still unfixed in `r44`).
- **Low (1):**
  - `LEAD Q44-G-0089-02` (`qubes-core-admin/qubes/app.py:604`, `QubesHost.get_vm_stats`): Stale `domid`-keyed identity cache in `self._stats_cache_data` without domain-stop invalidation or UUID check persists across `domid` reuse (misattributing `admin.vm.Stats` policy filtering by cached `name`) and permanently preserves `{"name": None}` entries (`KeyError` in `QubesVM.get_mem()`/`get_cputime()`; r44-only, previously noted as R3/S1 in `upstream-delta-2026-12-22.md`, still unfixed in `r44`).
