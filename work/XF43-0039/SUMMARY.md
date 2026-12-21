# Summary: XF43-0039 (Chunk X43-0039, `xen/arch/x86/mm.c:1409-2893`, tree `r43`)

## Counts
- Total functions: 30
- `clean`: 22
- `lead`: 5 (`promote_l3_table`, `promote_l4_table`, `demote_l3_table`, `demote_l4_table`, `_put_final_page_type`) -> 3 distinct defects
- `unreachable`: 0
- `not-built`: 3 (`current_locked_page_set`, `current_locked_page_check`, `current_locked_page_ne_check`, compiled out under `NDEBUG` / `!CONFIG_DEBUG`)
- Gate: `python3 /srv/lanes/xenwave/ledger_check.py X43-0039 LEDGER.tsv` -> `OK X43-0039 rows=30`

## Leads by Confidence
1. **X43-0039-02** (`xen/arch/x86/mm.c:1608`, `promote_l3_table` / `promote_l4_table`) — `defect: high`, `trigger under Qubes defaults: high`: `if ( i )` at lines `1608` and `1799` skips `old_guest_table` transfer and `partial_flags` handling at slot 0. On a 1-vCPU PV64 stub domain with zero preemption or races (`L4[0]=valid L3`, `L4[1]=L3_b`, `L3_b[0]=L2_b`, `L2_b[0]=valid L1`, `L2_b[1]=invalid`), `promote_l4_table` hits `ASSERT_UNREACHABLE()` (`mm.c:1826`) on debug builds and overwrites `old_guest_table = L4` (`mm.c:1829`) on release builds, permanently leaking `L2_b`'s general reference and stranding `L2_b` in `PGT_partial`; preempted slot-0 paths leak the retained child general ref similarly. Same code in `r44` and `dev-qubes` (slot-0 leak tracked in r44 as `X44-0112-02`).
2. **X43-0039-01** (`xen/arch/x86/mm.c:2773`, `_put_final_page_type` / `demote_l3_table` / `demote_l4_table`) — `defect: high`, `trigger under Qubes defaults: low`: when a `PGT_partial` L3/L4 page table has `nr_validated_ptes == 511` and `partial_flags == PTF_partial_set`, an `-EINTR` from slot 511's child `_put_page_type` bypasses `i < L*_PAGETABLE_ENTRIES - 1` (`mm.c:1956,1987`), and `_put_final_page_type` (`mm.c:2773`) unconditionally stamps `PGT_validated` onto the unvalidated page table. Trigger requires >= 2 PV64 vCPUs; default Qubes PV64 stub domains have `max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2329`). Same code in `r44` and `dev-qubes` (tracked in r44 as `X44-0112-01`).
3. **X43-0039-03** (`xen/arch/x86/mm.c:1998`, `demote_l4_table`) — `defect: medium`, `trigger under Qubes defaults: high` (counter underflow; downstream consumer `domain.c:1348` is `low`): unconditionally decrements `d->arch.pv.nr_l4_pages` on teardown of a failed partial L4 promotion whose `promote_l4_table` never incremented it (`mm.c:1844`). Same code in `r44` and `dev-qubes` (tracked in r44 as `X44-0112-03`).

## Model Record
- All steps (source-order audit, ledger recording, bug-class checklist, duplicate/variant/r44/Qubes-default verification, and summary): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, verified from session transcript; no refusal fallbacks occurred).
