# Council DOCS-XEN-WAVE-C7-SOL, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author openai/gpt-6.2-sol

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: ai-gateway/gemini/gemini-4-neon | 3 cuts applied, 0 not found | - | - | 362 s |
| reader docs.patch: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 249 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-XEN-WAVE-C7-SOL/round-3/cut-docs.patch` (3 cuts applied, 0 not found in the text).

### Cuts

- DELETE " on 22 December 2026"
- DELETE ", with 0 partial finds and 0 misses"
- DELETE "The audit will refresh this snapshot when the held retries and second-family triage reviews finish."

### Reader

1. This patch adds a 22 December 2026 status report (`docs/audits/xen-per-file-2026-12.md`) summarizing a per-file security audit of two Qubes-patched Xen trees (`r44` on Xen 4.22.0-1 and `r43` on Xen 4.19.6-9) and links it at the top of the Section 3 index table in `README.md`. The new page gives aggregate counts for chunk coverage, function and lead verdicts, calibration, cross-family source verification, lab reproduction outcomes (with 33 retries held by a 22 December provider outage), and early triage/reporting status, while disclaiming that these counts are not QSBs, XSAs, or distinct vulnerabilities.

2. Not stated. The patch contains only the documentation diff with no problem statement or motivation, and the new page reports only aggregate audit counts and opaque entry IDs without describing any concrete defect or impact on users today.

3. The patch edits `README.md` to insert a new top row in the Section 3 table pointing to `docs/audits/xen-per-file-2026-12.md`, and creates that 153-line Markdown page documenting the audit's scope and commit pins, chunk coverage (with a collapsed pass/redo breakdown), function verdicts, calibration note, source verification breakdown (including six same-family `needs-lab` entries and a collapsed note on uncounted collector rows), lab reproduction outcomes, reporting and triage status for `S1`, `S2`, and batches `B1`–`B9`, a collapsed model-attribution table, and an AI-assistance disclosure line.

4. Not stated. The text explains a few audit-methodology choices (why certain `r43` files were audited separately, why 11 data-only `BOOT` chunks were skipped, and why six same-family variants stayed in the collector), but it does not explain why this documentation change takes this structure, lives in a new standalone dated file instead of an existing coverage page, or sits at the top of `README.md`'s Section 3 table.

5. Before merging, I would check or ask the following:
- **Reconcile the chunk-ledger pass/redo table with the coverage totals:** In the first collapsed section (`Which chunk ledgers took one pass or needed a redo?`), `Written in one go` plus `Redone` sums to 44 for `r44 G` (versus 265 reviewed), 49 for `r44 D0` (versus 52), 59 for `r44 BOOT` (versus 60), 7 for `r43 G` (versus 84), 14 for `r43 BOOT` (versus 17), and 17 for `r43 D0` (16 + 1, which exceeds the 16 reviewed chunks). I would ask what a "chunk" and a "chunk ledger" are (especially since `r43` is described as 105 files yet has 118 chunks), why hundreds of reviewed chunks are missing from that table, and how `r43 D0` exceeds 16.
- **Add links and plain descriptions for existing tracker proofs and cited records:** `proofs/xenproject__xen__pae-pdpt-page-overrun/README.md` and `proofs/xenproject__xen__ptwr-x87-null-put-fpu/README.md` are already in the repository, yet the reporting table only lists `S1 (X44-0020-01)` and `S2 (X44-0075-01)` with no plain-language description and no link—even where S2 says "Evidence published in the tracker." Likewise, "the collector", "the index" of 62 entries, calibration records, and `Triage batches B1 to B4` / `B5 to B9` are cited without any link or explanation of how the 62 entries map to `S1`, `S2`, and `B1`–`B9`, and raw internal IDs (`V-001B-04`, `XV-R07`, `X44-0248-01`, `XV-015S`) are exposed with nowhere for a reader to look them up.
- **Check potential double-counting and unresolved accounting:** I would ask which non-`needs-lab` verdicts produced the 2 extra live reproductions—if either was `confirmed-source`, adding 51 live reproductions plus 11 source confirmations to get 62 double-counts it, and if either was `refuted` or `code-note`, its verdict appears stale. I would also check whether the six same-family `needs-lab` variants are double-counted alongside their replacement verification IDs in the 112 `needs-lab` / 1,225 lead totals, and what final verdict the 8 redone clean-row spot-check disagreements received.
- **Fill in missing provenance and undefined terms:** The commit table gives raw hashes for "Xen commit" and "Qubes commit" without naming or linking the repositories (for example, `qubes-vmm-xen` is never named), "selected dom0 tools" does not state which tools were in or out of scope, `code-note` (the largest verdict category at 517) is never defined, "Opus" is used in the visible body while only defined as Claude Opus 5.5 inside a collapsed section, and the opening disclaimer mentions only Qubes OS 4.3 even though `r44` is the primary tree.
- **Check `README.md` link style and placement:** Every existing link in `README.md` Section 3 uses reference-style Markdown defined at the bottom of the file, whereas the new row uses an inline link. I would also ask whether an in-progress, single-component snapshot belongs at the very top of Section 3 ahead of `Submissions` and `Upstream status of the security findings`, rather than lower down with the other coverage and audit notes.
- **Verify the numbers against the source snapshot:** Since the page notes there was no human review and links no underlying collector output, I would check the counts against the recorded audit data before merging.

6. From the visible body, I skimmed or would have skipped:
- "The first review recorded a verdict for each function in a chunk."
- "A second reviewer assessed the leads and spot-checked sampled clean rows."
- "The audit tracked lab results and reporting decisions separately from source verdicts."
- "A clean row means the first pass found no lead for that function."
- "“Not built” and “Unreachable” refer to the configuration and paths in scope."
- "All 3 calibration chunks finished, with 9 leads recorded."
- "These counts sit outside the production tables."
- "“Cross-family” means the source verifier used a different model family from the first pass."
- "These six are first-pass variants kept in the collector because they have lab records."
- "A replacement verification pass can list the same defect under another ID."

From the collapsed sections (which appear in the raw patch diff, though GitHub hides them until opened), I would have skipped these internal-bookkeeping sentences on a first pass:
- "`XV-R07` carries a courtesy cross-reference to `X44-0248-01`."
- "That lead is outside the verifier’s assigned set, so it does not count again."
- "`XV-015S` labels the `pirq_guest_force_unbind` spot check `clean-with-note` as well as `clean`."
- "The collector does not count that row in the spot-check totals."
- "The collector also excludes a set of lab checks with no linked lead or verifier in its input."
- "The model records distinguish the family that did the work from the intended routing."

7. There is no "Testing and verification" section in this text—the patch is a raw diff of `README.md` and `docs/audits/xen-per-file-2026-12.md`, whose only three collapsed sections are "Which chunk ledgers took one pass or needed a redo?", "Rows the coverage collector did not count", and "Models used at each step". If a PR wrapping this diff did include a "Testing and verification" fold, I would open it to check how the snapshot counts were generated and checked against the underlying audit records and whether links and Markdown rendering were verified, especially given the missing source links, the footer's note of no human review, and the count discrepancies in the chunk-ledger table. Among the collapsed sections that are actually present, I would open "Which chunk ledgers took one pass or needed a redo?" (to check consistency with the coverage table) and "Models used at each step" (to see what "Opus" in the visible prose refers to and check model separation), and skip "Rows the coverage collector did not count" unless reconciling exact totals.
