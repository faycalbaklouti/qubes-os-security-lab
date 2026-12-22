# XV-015S summary

Second review, from another model family, of the 30 leads that the Gemini 4 Neon reviewer lanes XF44-0135, -0137, -0138, -0142, -0144 and -0145 noted in Xen chunks X44-0135 to X44-0145. Lanes XF44-0136, -0139, -0141 and -0143 had no leads. Every verdict was decided from the r44 and r43 trees and from dev-qubes 119f9b8f47. Following the brief, I did not open XV-015's lane files. Their file names showed up in grep output while I searched the tracker, but I did not read their contents.

## Verdicts

| Verdict | Count | Leads |
|---|---|---|
| needs-lab | 10 | X44-0137-01, X44-0137-02, X44-0138-04, X44-0142-01, X44-0142-02, X44-0144-01, X44-0144-04, X44-0144-06, X44-0145-01, X44-0145-03 |
| code-note | 8 | X44-0135-01, X44-0138-02, X44-0138-03, X44-0138-05, X44-0138-07, X44-0138-09, X44-0138-11, X44-0145-02 |
| duplicate | 9 | X44-0138-08, X44-0138-10, X44-0142-03, X44-0142-04, X44-0142-05, X44-0142-06, X44-0144-02, X44-0144-03, X44-0145-04 |
| refuted | 3 | X44-0138-01, X44-0138-06, X44-0144-05 |
| confirmed-source | 0 | |

What the needs-lab leads would show if a test confirms them:

| Lead | What breaks | Who can trigger it |
|---|---|---|
| X44-0137-01 | no TLB flush for pages allocated while the TLB clock wraps | rare window; PV domain keeps a stale entry |
| X44-0137-02 | no TLB flush for frames given to a domain under construction (fixed upstream by XSA-511, not in r44/r43) | compromised PV stub domain, at every qube start |
| X44-0138-04 | speculative read past d->vcpu[] in XEN_DMOP_inject_event | stub domain |
| X44-0142-01 | MSI-X table emulation trusts the DM's gtable address | stub domain |
| X44-0142-02 | MSI-X adjacent access races fixmap teardown | stub domain / guest timing |
| X44-0144-01 | IRQ destroyed while a vector-move cleanup is pending | timing around pirq unmap |
| X44-0144-04 | rate-limit timer unmasks an IRQ after its last guest unbound | driver domain's device plus unbind inside 10 ms |
| X44-0144-06 | a deferred local APIC EOI is dropped after MSI unmap, blocking lower vectors on one CPU | driver domain or stub domain |
| X44-0145-01 | shared IRQ unbind reuses or double-frees irq_guest_action_t | two domains on one level GSI |
| X44-0145-03 | multi-vector MSI unmap leaves secondary vectors bound: freed action and a Xen BUG at domain teardown | compromised stub domain |

None of these is published or queued: under the brief, this lane only records verdicts. The new duplicates are X44-0145-04, which is EXP-U39-03 and was filed today as QubesOS/qubes-issues#11439, and X44-0142-04, which is EXP-U39-05 and was filed today as QubesOS/qubes-issues#11436. X44-0144-03 is the same defect as X44-0145-03, and X44-0144-02 the same race as X44-0146-04.

## Variants

I ran xenidx `similar` plus two `query` runs for each of the 27 leads that were not refuted (VARIANTS.md; raw output under xenidx/). They turned up one new location, V-015S-01 (hvm.c:4700, the same missing array_index_nospec() as X44-0138-04). It is a code-note: altp2m is disabled by default in libxl (libxl_types.idl:584, libxl_x86.c:831), so no Qubes domain reaches it.

## Clean-row sample

I re-reviewed 37 sampled clean rows: 3 per lane, except XF44-0139 with 1 clean row, and 6 for each of the four lanes whose ledgers were written in batches. I agree with all 37. On pirq_guest_force_unbind I add a note that points to leads X44-0145-01 and -03, which already cover it. REDO.tsv has only its header.

XF44-0136 has no clean rows, so it has no sample. For the extra 3 rows I drew from the clean rows left after the first sample, matching rows by name and start line, because some function names appear twice in a ledger (XF44-0137 lists BIGMEM variants of the page_list helpers).

## Ledger checks

ledger_check.py prints OK for all ten ledgers. LEDGER.times spread:

| Lane | Rows | Distinct seconds | Largest same-second batch | Reading |
|---|---|---|---|---|
| XF44-0135 | 39 | 33 | 3 | spread over 26 min |
| XF44-0136 | 6 | 6 | 1 | spread |
| XF44-0137 | 50 | 8 | 17 | written in one go (42 rows in batches of 11-17) |
| XF44-0138 | 31 | 31 | 1 | spread over 39 min |
| XF44-0139 | 1 | 1 | 1 | one row |
| XF44-0141 | 4 | 4 | 1 | spread |
| XF44-0142 | 38 | 20 | 12 | written in one go (17 rows in batches of 5-12) |
| XF44-0143 | 7 | 7 | 1 | spread |
| XF44-0144 | 57 | 10 | 13 | written in one go (47 rows in batches of 5-13) |
| XF44-0145 | 25 | 10 | 5 | partly batched; extra 3 rows sampled as a precaution |

For the batched lanes I sampled 3 more clean rows each, marked `ledger written in one go` in SPOTCHECK.tsv. None of them was wrong, so no lane goes into REDO.tsv.

## Model record

| Step | Model |
|---|---|
| Lead verification, verdicts and reasoning (VERIFY.md) | Claude Opus 5.5 (anthropic/claude-opus-5-5, part of it through the ai-gateway-anthropic route of the same model) |
| Variant search and verdict (VARIANTS.md) | Claude Opus 5.5 |
| Clean-row re-review (SPOTCHECK.tsv), ledger checks | Claude Opus 5.5 |
| Lane notes and this summary | Claude Opus 5.5 |

Fable was unavailable when the lane started (family.note), and the lane ran on Opus 5.5 throughout. Many turns were declined by the provider and retried on the same model. The transcript out.jsonl has assistant messages only from claude-opus-5-5 (providers anthropic and ai-gateway-anthropic), and no Gemini, GPT or Kimi model answered. The reviewers' family (Gemini 4 Neon) did no part of this review. This lane wrote no code and no text to be submitted.
