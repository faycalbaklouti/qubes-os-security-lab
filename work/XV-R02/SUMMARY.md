# XV-R02 summary

This is a second review of the five leads that the redo lane XF44-0117-R noted in chunk X44-0117 (r44, `xen/arch/x86/mm/hap/`: guest_walk*.c, hap.c, nested_ept.c). The redo lane ran on Gemini 4 Neon. This lane ran on Claude Opus 5.5 and did source review only, with no tests. The first pass of the chunk, XF44-0117, was already verified by XV-013 and is not repeated here; VERIFY.md points to its verdicts where leads overlap.

## Verdicts

| Verdict | Count | Leads |
|---|---:|---|
| needs-lab | 1 | X44-0117R-01 |
| code-note | 2 | X44-0117R-02, X44-0117R-05 |
| duplicate | 2 | X44-0117R-03 (XV-013:X44-0117-02), X44-0117R-04 (XV-013:X44-0117-03, XSA-27) |
| confirmed-source | 0 | |
| refuted | 0 | |

Variants: one new location, V-R02-01 (`hap/guest_walk.c:48`), rated code-note. In PAE mode the software page walk takes the PDPT frame from all 64 bits of CR3, while the CPU uses only the low 32.

The most important result is R-01. It contains the known X44-0059-01 (CR3 truncation, needs-lab since XV-007) and a second, new way to reach the same release-build `BUG()`. When the CR3 frame's populate-on-demand fails because the PoD cache is empty, `hap_update_paging_modes()` ignores the failure, and `vmx_load_pdptrs()` retries the populate under `paging_lock`. That path needs no high CR3 bits, so a fix for X44-0059-01 has to cover it as well. Both can share one lab test, and VERIFY.md describes what it should observe. No lab lane has tested X44-0059-01 yet.

## Sample agreement

`awk -F'\t' '$7=="clean"' LEDGER.tsv | cut -f1 | shuf -n 3 --random-source=<(yes R02)` over the lane's 21 clean rows picked `flush_tlb`, `hap_p2m_ga_to_gfn` and `hap_p2m_tlb_flush`. Two of the three agree. `hap_p2m_ga_to_gfn` should have been a lead: it has the known `PFEC_implicit` defect X44-0117-01 (XV-013 code-note). The redo lane missed it, and its brief kept it away from the first lane's files. So XF44-0117-R is in REDO.tsv.

## Ledger checks

| Check | Result |
|---|---|
| `ledger_check.py X44-0117 LEDGER.tsv` | `OK X44-0117 rows=43` on the lane's aws2 copy, whose md5 matches the lab-host copy in R/XF44-0117-R |
| `LEDGER.times` | 43 lines, one per function, from 08:25:06Z to 08:51:19Z, inside a session that ran from 08:22:19Z to 09:03:53Z. The transcript shows each row and its time appended in its own tool call, next to the source reads for that function. So the ledger was not written in one go, and no extra sample was needed. |

## Model record

| Step | Model |
|---|---|
| Reviewer lane XF44-0117-R, all steps | `ai-gateway/gemini/gemini-4-neon`: 635 of 635 assistant messages in /srv/lanes/XF44-0117-R/out.jsonl |
| This lane: code reading, verdicts, variant search, spot checks, ledger checks, all files written | `anthropic/claude-opus-5-5` (thinking max): every assistant message in this lane's transcript (70 in the session file and 306 in out.jsonl, counted at 2026-12-21T10:13:18Z) |

Two earlier attempts at this turn were declined by the same model, and the refusal fallback ran it again on the same model. No Gemini model or other fallback answered any part of it. So the two lanes are from different model families (Google and Anthropic).

## Other notes

- No submission, queue item or text was prepared, so there was nothing to check for duplicates. None of these leads appears in `docs/submissions.md` or in the JUDGE-QUEUE. The style check doesn't apply, because nothing here is meant to be posted.
- The redo lane's SUMMARY.md says PoD is on by default for HVM qubes without PCI devices. That is true only for HVM qubes that announce Qubes services (`is_memory_balancing_possible()`). PVH AppVMs on a dom0 kernel with the hotplug marker use memory hotplug instead (VERIFY.md, R-01, Reach).
- Not checked: the R-01 trigger on a live system. That is the lab test VERIFY.md describes.
- `skills loaded: qubes-code-quality (SKILL.md, references/repos/xen.md) 2026-12-21T09:27:05Z`
