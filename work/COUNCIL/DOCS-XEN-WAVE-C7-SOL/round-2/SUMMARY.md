# Council DOCS-XEN-WAVE-C7-SOL, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author openai/gpt-6.2-sol

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: ai-gateway/gemini/gemini-4-neon | 7 cuts applied, 0 not found | - | - | 302 s |
| reader docs.patch: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 196 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-XEN-WAVE-C7-SOL/round-2/cut-docs.patch` (7 cuts applied, 0 not found in the text).

### Cuts

- DELETE ": 10 in r44 and 1 in r43"
- DELETE ", with 0 partial finds and 0 misses"
- DELETE "that do not count as cross-family"
- DELETE "They have these ledger IDs:"
- DELETE "at this cutoff"
- DELETE "A second pass alone does not establish cross-family review."
- DELETE ", with cross-family status counted above"

### Reader

1. This patch adds a December 22, 2026 status snapshot for the Xen per-file audit (`docs/audits/xen-per-file-2026-12.md`) and links it from the top of the index table in section 3 of `README.md`. The new page summarizes chunk and function-verdict coverage across the Qubes OS R4.4 (Xen 4.22.0-1) and R4.3 (Xen 4.19.6-9) trees, calibration, cross-family source verification of 1,225 leads, live lab outcomes with 33 retries held by a provider outage, and reporting status for two specific entries and nine triage batches. It also lists the AI models recorded for each stage and closes with an AI-assistance disclosure noting that GPT 6.2 Sol checked the snapshot and rendered pages without human review.

2. Not stated.

3. The patch inserts a new first row into the section 3 table of `README.md` with an inline link to `docs/audits/xen-per-file-2026-12.md`, and creates that 148-line Markdown page. The new page documents the audited Xen and Qubes commits and dom0 patch counts, the G/D0/BOOT scope classes, chunk coverage (with a collapsed redo table), first-pass function verdict counts, calibration results, source verification verdicts and six same-family exceptions (with a collapsed note on collector exclusions), live lab outcomes and reporting status for `S1`, `S2`, and batches `B1` through `B9` (linking to `../submissions.md`), and the models used per step.

4. Not stated for the documentation format or `README.md` placement. Within the audit methodology itself, the page explains a few scoping decisions—why 105 `r43` files were reviewed separately, why 11 data-only `BOOT` chunks were skipped, and why six same-family `needs-lab` entries stay in the collector—but does not explain why this report lives as a standalone snapshot page placed above `Submissions` in `README.md` rather than extending an existing coverage page.

5. Before merging, I would check or ask about the following:
- **Reconcile the 201-lead gap between function verdicts and source verification.** The first-pass `Function verdicts` tables total 1,024 `Lead` rows (614 + 109 + 73 = 796 on `r44`, plus 183 + 31 + 14 = 228 on `r43`), while the opening paragraph and `Source verification` table report 1,225 leads (517 + 11 + 488 + 112 + 97 = 1,225). Explain where the extra 201 leads came from (for example, multiple leads per function or added variants) so the two sections do not appear to contradict each other.
- **Fix or explain the collapsed chunk-ledger redo table.** Its row sums do not match the `Coverage by tree and class` table right above it: `r44 G` shows 36 + 8 = 44 against 265 reviewed chunks, `r43 G` shows 6 + 1 = 7 against 84 reviewed chunks, `r44 D0` shows 49 against 52, `r44 BOOT` shows 59 against 60, `r43 BOOT` shows 14 against 17, and `r43 D0` shows 16 + 1 = 17, which exceeds the 16 reviewed chunks. Clarify what "chunk ledgers" counts here or correct the table.
- **Link published proof pages and replace or explain opaque internal IDs.** Under `Lab results and reporting status`, `S1` (`X44-0020-01`) and `S2` (`X44-0075-01`) have no plain-English summary of what the bugs are and no links, even though `S2` says evidence is published in the tracker and both proof pages already exist in this repository (`proofs/xenproject__xen__pae-pdpt-page-overrun/README.md` and `proofs/xenproject__xen__ptwr-x87-null-put-fpu/README.md`). Likewise, internal identifiers (`V-001B-04` through `V-026-01`, `XV-R07`, `X44-0248-01`, `XV-015S`, `S1`, `S2`, and `Triage batches B1 to B4` / `B5 to B9`) have no public links, definitions, or item counts showing how the 62 findings divide across batches.
- **Clarify the two non-`needs-lab` live reproductions.** The lab section adds "Two leads with other verdicts also reproduced live" into the 62 findings total (51 live reproductions + 11 source confirmations). State which verdicts those two leads had and confirm whether any `duplicate` or `refuted` entry is being counted as a finding.
- **Identify the repositories behind the commit hashes and explain file-to-chunk scope.** The commit table gives short SHAs without naming the upstream Xen or Qubes repositories or branches, and the text cites 105 `r43` files alongside 118 total `r43` chunks (117 reviewed plus 1 data-only) without stating `r44`'s file count or how files map to chunks. I would also verify the `64` and `84` dom0 patch counts against those exact Qubes commits.
- **Tighten model references and the closing disclosure.** The text mentions "the provider of Opus" and "the Opus model family" before defining `Opus` later under `Models used`. The sentence about distinguishing actual vs. intended routing is never reflected in the table below it, and only one row qualifies its model with "in the finder records." Also check why the `Models used` table credits Neon for report plan and prose review while the closing AI-assistance sentence mentions only GPT 6.2 Sol.
- **Match `README.md` conventions and fix punctuation typos.** Every other row in `README.md` section 3 uses reference-style links defined at the bottom of the file, whereas the added row uses an inline link; also confirm whether an incomplete `docs/audits/` snapshot belongs above `Submissions` and `Upstream status of the security findings`, and align date style (`22 December 2026` in `README.md` vs. `December 22, 2026` in the new page). Remove the stray spaces before periods on lines 86 and 122 of the new page and the trailing spaces on lines 86 and 130.

6. Sentences I skimmed or would have skipped:
- "The first review recorded a verdict for each function in a chunk."
- "A second reviewer assessed the leads and spot-checked sampled clean rows."
- "The audit tracked lab results and reporting decisions separately from source verdicts."
- "A clean row means that pass did not record a lead for the function."
- "“Not built” and “Unreachable” refer to the configuration and paths in scope."
- "All 3 calibration chunks finished, with 9 leads recorded."
- "All 1,225 leads had a verdict, with 0 second passes pending."
- "These six are first-pass variants kept in the collector because they have lab records."
- "A replacement verification pass can list the same defect under another ID."
- "`XV-R07` carries a courtesy cross-reference to `X44-0248-01`."
- "That lead is outside the verifier’s assigned set, so it does not count again."
- "`XV-015S` labels the `pirq_guest_force_unbind` spot check `clean-with-note` as well as `clean`."
- "The collector does not count that row in the spot-check totals."
- "The collector also excludes a set of lab checks with no linked lead or verifier in its input."
- "The audit will refresh this snapshot when the held retries and second-family triage reviews finish."
- "The model records distinguish the family that did the work from the intended routing."

7. There is no "Testing and verification" section in this patch—the only collapsed sections are `Which chunk ledgers took one pass or needed a redo?` and `Rows the coverage collector did not count`. If a "Testing and verification" section were present, I would open it before merging, because the disclosure states the snapshot was checked and rendered by GPT 6.2 Sol without human review, and the unexplained count mismatches (1,024 vs. 1,225 leads and the chunk-ledger totals not matching reviewed chunks) mean I would want to see exactly how the numbers were collected, checked against the audit records, and verified for broken or missing tracker links.
