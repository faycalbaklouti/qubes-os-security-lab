# XV-031: variant search for the leads of XF43-0037 to XF43-0046

For each of the 31 leads I did not refute, I ran one `xenidx.py similar` on the lead's function and two `query` runs that describe its code pattern, all on tree r43, in one batch with one model load (`work/variant-search/vspec.json` lists the searches, `vres.json` the hits). I read the top 10 hits of each. Most were the lead function's own callers and siblings, or sites that earlier lanes already recorded. Four locations are new. Line numbers are r43.

## LEAD V-031-01 | xen/arch/x86/mm/p2m.c:104 | `p2m_change_entry_type_global()` walks the altp2m views without `altp2m_list_lock`
VERDICT V-031-01: code-note

The loop reads `altp2m_eptp[i]` under the host p2m lock only (p2m.c:104-118), as X43-0044-05 does. A concurrent `p2m_destroy_altp2m_by_id()` can reset the view between that read and `p2m_lock(altp2m)`, and the call then works on a reinitialised view. This loop doesn't touch `logdirty_ranges`, so the NULL rangeset of X43-0044-05 doesn't apply. What remains is the reset itself: `p2m_reset_altp2m()` frees and reallocates the view's EPT `invalidate` mask and ignores a failure of `ept_p2m_init()` (altp2m.c:320-321). Reach and status are those of X43-0044-05: only dom0 can enable altp2m (`HVM_PARAM_ALTP2M` needs `XSM_PRIV`), and Qubes never does. The reviewer named this site in the body of X43-0044-05.

## LEAD V-031-02 | xen/arch/x86/mm/p2m.c:139 | `p2m_memory_type_changed()` walks the altp2m views without `altp2m_list_lock`
VERDICT V-031-02: code-note

The same unlocked walk as V-031-01 (p2m.c:139-154), with the same reach (altp2m only) and the same remaining hazard. Named in the body of X43-0044-05.

## LEAD V-031-03 | xen/arch/x86/mm/p2m.c:1003 | `p2m_finish_type_change()` walks the altp2m views without `altp2m_list_lock`
VERDICT V-031-03: code-note

The same unlocked walk (p2m.c:1003-1021), reached from a stub domain's `XEN_DMOP_map_mem_type_to_ioreq_server` with flags 0 when altp2m is active. The finder's ledger row records this gap and judges it inactive under Qubes defaults, which matches my reading.

## LEAD V-031-04 | xen/arch/x86/mm/p2m-ept.c:320 | `ept_next_level()` uses an index derived from the gfn with no `array_index_nospec()`
VERDICT V-031-04: code-note

This is the Intel (EPT) counterpart of the speculative part of X43-0043-03. `index = *gfn_remainder >> shift` (p2m-ept.c:320) is bounded only by an `ASSERT()` (:323, compiled out in release builds) and by the callers' architectural checks (`ept_set_entry()` refuses gfns beyond the walk length at :821, and `ept_get_entry()` stops above `max_mapped_pfn`). Under misprediction of those branches the walk could read past the table. That is a hardening gap with the same weight as X43-0043-03, reachable by any HVM or PVH qube on Intel. Architecturally the walk is sound: each entry is read once with `atomic_read_ept_entry()` (:330).

## Checked, nothing new

- X43-0038-02: the other callers of `put_page_from_l1e()` (`create_grant_pv_mapping()`, `replace_grant_pv_mapping()`, `ptwr_emulated_update()`, `demote_l1_table()`) are already X44-0094-01, X44-0094-02, V-012-10 and X44-0112-04.
- X43-0039-01 and X43-0039-02: `demote_l2_table()` and `promote_l2_table()` have the same `i < 511` and `if ( i )` tests. They are already V-012-06 and V-012-08 (XV-012), and both functions are identical in r43 and r44.
- X43-0040-02: `vcpu_destroy_pagetables()` handles `-EINTR` correctly (mm.c:3274-3282). It held a full reference, so `old_guest_table_partial = false` is right there.
- X43-0042-01: `__set_fixmap_x()` drops the same return value, but it is only used by Hyper-V guest support, which isn't built (`# CONFIG_HYPERV_GUEST`).
- X43-0044-02 and X43-0044-03: `clear_mmio_p2m_entry()` and `p2m_remove_identity_entry()` check both the type and the MFN before they clear an entry.
- X43-0045-01: the other `struct npfec` initialisers are correct (svm.c:1605-1608 uses `!!`, vmx.c:3792-3795 copies 1-bit fields, hvm/emulate.c:1151-1153 takes a `bool`).
- X43-0041-03 and X43-0041-05: `mmcfg_intercept_write()` has the same `offset != cr2` test, but an HVM guest reaches it only as the hardware domain (hvm.c:2025), and Qubes dom0 is PV. `hvm_emulate_one_mmio()` is X43-0015-04.
- X43-0046-01, X43-0046-03, X43-0046-05 and X43-0046-06: the compat siblings in compat/memory.c are already X44-0130-01 to X44-0130-08 (XV-014).
- X43-0043-01, X43-0043-02, X43-0044-01, X43-0044-04, X43-0045-02, X43-0046-02 and X43-0046-04: the hits were the lead functions' own callers, the EPT twins already judged by XV-013 (X44-0120-01, X44-0120-03), or the grant-table status-frame functions covered by XSA-540.
