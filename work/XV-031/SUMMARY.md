# XV-031 summary: second review of XF43-0037 to XF43-0046

The ten finder lanes raised 33 leads in r43 (Xen 4.19.6, release4.3 rel 9) memory-management code: mm.c, p2m-pt.c, p2m.c, memory.c, and the headers asm/mm.h and page.h (XF43-0037 raised none). None of them needs a new lab test. Twenty-six repeat a defect that an earlier record already covers, five are real but have no reach or no effect beyond the calling domain under Qubes defaults, and two are refuted. Every verdict comes from reading the code: I ran no test and wrote no test code. Two reads of the shipped r43 binary (objdump of the setup lane's `xen-syms`) settle what the compiled code does.

## Verdicts

| Verdict | Count | Leads |
|---|---:|---|
| duplicate | 26 | see below |
| code-note | 5 | X43-0043-03, X43-0044-02, X43-0044-03, X43-0044-05, X43-0045-01 |
| refuted | 2 | X43-0041-04, X43-0046-07 |
| needs-lab | 0 | |
| confirmed-source | 0 | |

What the 26 duplicates point at:

| Earlier record | Its verdict | r43 leads |
|---|---|---|
| X44-0111-01, X44-0112-01, X44-0112-02, X44-0112-04, X44-0113-02, X44-0113-04 (XV-012), X43-0020-01 (XV-029) | needs-lab | X43-0038-01, X43-0038-02, X43-0039-01, X43-0039-02, X43-0040-02, X43-0040-04, X43-0040-05, X43-0043-01 |
| X44-0112-03, X44-0113-03, X44-0115-01, X44-0124-01, X44-0124-02, X44-0132-05, X44-0132-06, X44-0132-09 | code-note | X43-0039-03, X43-0040-03, X43-0042-01, X43-0044-01, X43-0044-04, X43-0046-06, X43-0046-05, X43-0046-04 |
| X44-0133-01 (XV-014) | confirmed-source | X43-0046-03 |
| XSA-540, XSA-550 | absent from r43 | X43-0045-02, X43-0046-01 |
| tracker C-01 and the r43 sub-page proof | tracker items | X43-0041-03 (C-01), X43-0041-05 (proof) |
| tracker C-02 | tracker item | X43-0041-01, X43-0041-02 |
| tracker 11327-08, EXP-U4-04, the EXP-U26 and EXP-U68 note on f78ced6adb | tracker items | X43-0043-02 (11327-08), X43-0046-02 (EXP-U4-04), X43-0040-01 (f78ced6adb) |

The eight needs-lab duplicates use the same code in r43 as in their r44 records, so those lab tests cover R4.3. The Qubes OS 4.3.2 bare-metal hosts run that code.

## What is new

- X43-0045-01 is a real upstream bug in all three trees. Since `ddf820e1d6` (2021), `paging_gva_to_gfn()` stores `*pfec & PFEC_write_access` and `*pfec & PFEC_insn_fetch` into 1-bit fields, which keep only bit 0. So nested HVM ignores L1's write and execute restrictions for writes and fetches that Xen emulates for an L2 guest. Qubes never enables nested HVM, and the effect stays inside one domain, so this is a tracker note or a plain upstream bug report.
- X43-0044-02 and X43-0044-03 are one R4.3 backport gap. r43 lacks upstream `b04114ae2d` ("correct old entry checking in p2m_remove_entry()", Xen 4.21), which r44 has. A two-vCPU HVM or PVH qube can race its own p2m and desynchronise its M2P or clobber its own grant mapping. The cross-domain case needs grant tables v2, which are off by default. This is a tracker note for qubes-vmm-xen release4.3.
- X43-0044-05 and V-031-01 to V-031-03: the altp2m loops of p2m.c read `altp2m_eptp[]` without `altp2m_list_lock`, so a view destroyed concurrently can hit a NULL rangeset. Only dom0 can enable altp2m, and Qubes never does.
- X43-0043-03 and V-031-04: the finder's claim that r43's XSA-538 fix is incomplete doesn't hold, since r43 carries the upstream bound unchanged and no caller can pass a larger gfn. What remains is a speculation-hardening gap (no `array_index_nospec()`) in the AMD and Intel p2m walks.

Where I differ from the finder: X43-0041-04 has no reachable effect (the emulator ops can't produce a write wider than 8 bytes, and release builds drop such a write). X43-0046-07 can't run on a Qubes host (vNUMA is never configured). For X43-0043-01, the shipped binary loads each p2m entry once, so the torn-read part doesn't occur. The teardown part stays with X43-0020-01. Two earlier Claude records disagree there: XV-013 refuted X44-0123-04, while XV-012 and XV-029 read it as needs-lab. My reading of the r43 libxl destroy order (`VERIFY.md`) makes the overlap unlikely but not impossible, so I left it with the needs-lab record.

## Sample of clean rows

I re-reviewed 30 rows, three per lane, drawn with `shuf -n 3 --random-source=<(yes 031)` from the rows marked clean. I agree with all 30 (`SPOTCHECK.tsv`). One of them, `p2m_finish_type_change()` in XF43-0044, carries the altp2m gap of V-031-03, but the finder recorded it in that row and judged it inactive under Qubes defaults. So nothing was missed.

## Ledger checks

`ledger_check.py` passes for all ten ledgers (`OK X43-00nn rows=n`, rows 15 to 45). Every LEDGER.times has one line per ledger row, and its times are spread over 7 to 20 minutes of a 17 to 41 minute session. XF43-0038 and XF43-0044 wrote their times in batches (7 and 9 distinct timestamps). That still isn't "in one go", so REDO.tsv has only its header. The two names that appear twice in XF43-0038's times are the `#ifdef` pairs `dec_linear_entries()` and `dec_linear_uses()`, which the ledger also lists twice.

## Models

| Step | Model (from the transcripts) |
|---|---|
| Finding (XF43-0037 to XF43-0046) | `ai-gateway/gemini/gemini-4-neon` for every assistant message (250 to 390 per lane) |
| Verification, variant search, spot check, ledger audit, these notes | `anthropic/claude-opus-5-5` for every assistant message of this session (no refusal fallback answered) |

## Files

`VERIFY.md` (verdict lines first), `VARIANTS.md` (V-031-01 to V-031-04), `SPOTCHECK.tsv`, `REDO.tsv`, and in `work/`: the variant searches (`variant-search/vspec.json`, `vres.json`), the disassembly (`p2m_pt_get_entry.r43.dis`, `_get_page_type.r43.dis`, `get_page_from_l1e.r43.dis`) and the two helper scripts (`fnx.py` extracts a function from dev-qubes, `disas.py` disassembles one symbol).

Nothing was queued and nothing is proposed for publishing. No lead is a verified security fix or a reply owed to a maintainer, and non-security submissions are stopped. I prepared no text to be posted, so `style-check` had nothing to run on.
