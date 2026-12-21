# XV-011B summary

Second reviewer, from another model family, for the Gemini 4 Neon reviewer lanes XF44-0094, XF44-0095 and XF44-0097 to XF44-0104 (Xen chunks X44-0094 to X44-0104). This is the second pass after XV-011, whose files I did not open. All work is code review: no test or demonstration code was written or run.

## Verdicts on the 20 leads

| Verdict | Count | Leads |
|---|---|---|
| needs-lab | 3 | X44-0097-03, X44-0099-01, X44-0103-01 |
| code-note | 7 | X44-0094-03, X44-0095-01, X44-0097-01, X44-0102-01, X44-0102-02, X44-0102-03, X44-0104-02 |
| duplicate | 8 | X44-0094-01 and X44-0094-02 (X44-0112-04), X44-0095-02 (X44-0020-01), X44-0098-01 (tracker EXP-U67-02), X44-0099-02 (XSA-540), X44-0101-01 (X44-0004-01), X44-0101-02 (X44-0037-03), X44-0104-01 (upstream 3a6cb6aae4) |
| refuted | 2 | X44-0097-02, X44-0101-03 |
| confirmed-source | 0 | |

XF44-0100 noted no leads.

The three needs-lab leads, most important first:
- X44-0103-01: `evtchn_destroy()` calls `evtchn_fifo_destroy()` without `event_lock`, while a stub domain's EVTCHNOP_reset on its guest can run the same teardown under the lock during the guest's destruction. If the two overlap, the FIFO structures are freed twice and the guest's control-block and event-array pages lose two references. No earlier record has it, and staging is unchanged. A test has to show whether the overlap is reachable with libxl's destroy order.
- X44-0099-01: the `gnttab_acquire_resource()` loop indexes `vaddrs[frame + i]` with no speculation clamp, and in r44 the loaded value feeds the PDX lookup table in `virt_to_mfn()`, a dependent load. It is reachable by a stub domain. The same class is tracker UARCH-01 for ioreq.c; a timing test has to show whether it leaks.
- X44-0097-03: two bytes of uninitialised hypervisor stack are copied to the guest on `unmap_common()`'s crash path. It needs a compromised stub domain plus two cooperating domains and is low priority. XV-030 judged the r43 copy the same way.

Where I differ from the reviewers' headers: the PV-only leads are reachable from PV stub domains, not only from dom0 (X44-0094-01/-02 need two cooperating stub domains, and X44-0094-03 is a debug-build assertion only). X44-0097-01 is a double read in the source that both shipped binaries compile to one load. X44-0097-02 and X44-0099-02 are unreachable because patch 1015 disables grant v2 (and XSA-540 fixed them upstream). The wrong FIFO clamp in X44-0104-01 can't take the index outside its 128-entry array. X44-0101-03 has no gadget, because the read stays in the guest's own shared_info page.

## Variants

57 `xenidx.py` runs (`similar` plus two `query` runs per lead that isn't refuted; leads in one function share a similar run), plus greps for patterns that can be matched exactly. There are six new locations. V-011B-01 (32-bit PV twin of the X44-0094-03 assertion), V-011B-03 (PV `iret` writing through `dummy_vcpu_info`), V-011B-04 (`alloc_unbound_xen_event_channel()` locking before XSM) and V-011B-06 (`gnttab_release_mappings()` trusting a stale maptrack domid, unreachable because Qubes patch 1011 never reuses a domid) are refuted. V-011B-02 (`unmap_and_replace()` status copy) is a duplicate of V-030-03, and V-011B-05 (`get_ioreq_server()` without a speculation clamp) is a duplicate of X44-0140-05.

## Sample of clean rows

| Lane | Clean rows | Sampled | Agree |
|---|---|---|---|
| XF44-0094 | 2 | 2 | 2 |
| XF44-0095 | 0 | 0 | - |
| XF44-0097 | 11 | 3 | 3 |
| XF44-0098 | 17 | 3 | 3 |
| XF44-0099 | 5 | 3 | 3 |
| XF44-0100 | 3 | 3 | 3 |
| XF44-0101 | 2 | 2 | 2 |
| XF44-0102 | 36 | 6 | 6 |
| XF44-0103 | 7 | 3 | 3 |
| XF44-0104 | 28 | 6 | 6 |

I agree with all 31 sampled clean verdicts (seed `011B`, `shuf -n 3 --random-source=<(yes 011B)` over the clean rows, and the same command over the remaining clean rows for the extra three). None is a miss. Where a sampled function takes part in a defect recorded elsewhere, the reason column names it: X44-0097-03 (`unmap_grant_ref()`), X44-0103-01 (`cleanup_control_block()`), the X44-0004-01 class of the shared `dummy_vcpu_info` (`local_events_need_delivery()`, `local_event_delivery_enable()`, harmless at these sites under Qubes defaults), X44-0094-02 (`steal_linear_address()`), X44-0101-02 (`evtchn_2l_clear_pending()`), V-011B-04 (`alloc_unbound_xen_event_channel()`), the existence oracle of the X44-0102-03 class (`gnttab_copy_lock_domain()`), XV-030's X43-0036-03 (`gnttab_map_frame_begin()`), and the `has_pirq()` gate that upstream hardening e4956d5e6b adds (`evtchn_bind_pirq()`). REDO.tsv has only its header.

## Ledger checks

`ledger_check.py` passes for all ten ledgers (rows: 0094 4, 0095 1, 0097 15, 0098 20, 0099 13, 0100 5, 0101 7, 0102 41, 0103 12, 0104 33), and the local copies match the lab host's files byte for byte. LEDGER.times has one line per function, spread over the session, in eight lanes. XF44-0102 has 41 lines under only 7 distinct timestamps, in bursts of up to 10, and XF44-0104 wrote 20 of its 33 lines in four bursts one second apart. So those two ledgers were written in one go, and I sampled 6 clean rows in each. All 6 were right, so neither lane needs a redo.

## Model record

| Step | Model |
|---|---|
| Lead verification (reach, defect, effect, newer code, earlier reports) | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, thinking max) |
| Variant runs and triage | Claude Opus 5.5 |
| Clean-row sampling and re-review, ledger checks | Claude Opus 5.5 |
| VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, SUMMARY.md | Claude Opus 5.5 |

From this lane's own transcript: 737 assistant messages, all from `claude-opus-5-5` (provider anthropic). Several turns were declined and retried on the same model through the Claude-only refusal chain, and no Gemini or GPT model answered any part. The ten reviewer lanes ran on Gemini 4 Neon, so this review is from another model family.

## Files

VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, this SUMMARY.md, NOTES.md (hosts, boot ids, skills line), SAMPLING.md (sampling commands and the LEDGER.times reading), xenidx-runs.txt and xenidx-runs2.txt (raw runs), and run_xenidx.sh and run_xenidx2.sh. Nothing is for publication, so there is no proof-for-publish folder.
