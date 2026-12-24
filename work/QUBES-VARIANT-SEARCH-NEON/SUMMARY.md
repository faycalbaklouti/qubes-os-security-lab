# QUBES-VARIANT-SEARCH-NEON Summary

Completed systematic semantic, similarity, and caller/callee variant search with `work/qubeswave/qubesidx.py` across all **18/18** `qsb_yes` leads from `work/QUBES-QSB-RANK-NEON/QSB-RANKED.tsv` on both the **R4.4** (`14` repos, `3,545` indexed records) and **R4.3** (`11` delta repos, `2,197` indexed records) trees, verifying every top non-self hit directly against `{r44,r43}/` and deduplicating against `ALL-LEADS.tsv` (`572` rows), `history.tsv` (`635` rows), and the QSC missed-defect tables.

## Headline Counts

- Source leads searched: **18 / 18** (`qsb_yes` ranks 1-18)
- Recorded candidate evaluations (`VARIANTS.tsv`): **48 rows**
  - **`new-variant`**: **11** (`0` QSB-eligible; all `11` are legacy, opt-in, deferred-template, or functional/reliability siblings)
  - **`already-tracked`**: **17**
  - **`safe`**: **20**

## Key Takeaway

No missed **QSB-eligible** sibling isolation breaks were found across R4.4 or R4.3 for any of the 18 `qsb_yes` leads. The 11 newly identified variants cluster around four areas:

1. **Legacy iptables conntrack ordering (Rank 2 `Q44-G-0145-01`):** `qubes/ext/r3compatibility.py:103` (R4.3-only) and dormant `network/iptables:37` / `network/ip6tables-enabled:37` (R4.4 & R4.3) reproduce the `RELATED,ESTABLISHED` before `vif+ -> vif+` DROP ordering.
2. **Preload freshness & deferred-template / non-recursive feature propagation (Ranks 8, 9, 17):**
   - `qubes/storage/file.py:293` (`FileVolume.is_outdated` hardcoded `False`, R4.4 & R4.3, opt-in `file` pool)
   - `qubes/vm/templatevm.py:164` (`on_property_set_child` omits `property-reset:*` and `virt_mode`, R4.4 & R4.3)
   - `qubes/vm/templatevm.py:49` (`TemplateVM.appvms` ignores `active_template`, R4.4)
   - `qubes/vm/qubesvm.py:335` (`_default_kernelopts` ignores `active_template`, R4.4)
   - `qubes/vm/dispvm.py:417` (non-recursive `features.get("ephemeral-storage")` at creation, plus `active=True` vs `active=False` mismatch at `:506`/`:509`, R4.4)
   - `qubes/ext/gui.py:190` (`:226`, `r43:160,:202`, non-recursive `features.get("gui", True)` hanging `qubes.WaitForSession` on headless `gui=0` templates, R4.4 & R4.3)
3. **VM startup cancellation & post-spawn teardown (Rank 18 `Q44-G-0136-01`):**
   - `qubes/vm/qubesvm.py:1583` (`:1583,:1624,:1678,:1727,:1740`, `CancelledError` from `cancel_start()` bypasses all four `except Exception` cleanup blocks and leaves `_power_state="Transient"`, R4.4)
   - `qubes/vm/qubesvm.py:1646` (`r44:1641-1684`, `r43:1496-1537`, post-`createWithFlags` failure stops storage without destroying the paused Xen domain, R4.4 & R4.3)
4. **R4.4 qmemman reboot reservation (Rank 15 `Q44-G-0114-03`):**
   - `qubes/qmemman/systemstate.py:99` (`save_mem` compares `int` domid against `str` domid and indexes `list` with `"maxmem_kb"`, R4.4)

## Deliverables

- `work/QUBES-VARIANT-SEARCH-NEON/VARIANTS.tsv`
- `work/QUBES-VARIANT-SEARCH-NEON/REPORT.md`
- `work/QUBES-VARIANT-SEARCH-NEON/SUMMARY.md`
- `work/QUBES-VARIANT-SEARCH-NEON/STATUS`
