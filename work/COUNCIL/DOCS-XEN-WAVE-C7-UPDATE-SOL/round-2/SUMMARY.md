# Council DOCS-XEN-WAVE-C7-UPDATE-SOL, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author openai/gpt-6.2-sol

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: ai-gateway/gemini/gemini-4-neon | 0 cuts applied, 0 not found | - | - | 203 s |
| reader docs.patch: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 221 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-XEN-WAVE-C7-UPDATE-SOL/round-2/cut-docs.patch` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This diff updates `docs/audits/xen-per-file-2026-12.md` to a 17:35 UTC 22 December 2026 snapshot of the Xen per-file audit. It refreshes the lead, spot-check, lab-outcome, and triage-batch figures, removes the collapsed note about excluded collector rows and the outage explanation for pending retries, and adds a new section linking companion non-security notes, eight Xen proof pages, and an upstream `xen-devel` patch.

2. Not stated. The file is a raw unified diff of the documentation page with no accompanying description explaining what is wrong today or who is affected, beyond what can be inferred from the replaced counts and missing links.

3. The patch updates `docs/audits/xen-per-file-2026-12.md` in four ways:
   - Updates the snapshot timestamp to 17:35 UTC on 22 December 2026 and adjusts the counts: total leads from 1,225 to 1,226 (`needs-lab` from 112 to 113 and same-family `needs-lab` from 6 to 7 by adding `V-001B-03`), clean-row spot checks from 1,418 to 1,419 (1,410 to 1,411 agreed), `needs-lab` outcomes (reproduced from 49 to 55, blocked from 27 to 28, pending lab retry from 33 to 27), other-verdict reproductions from 2 to 3, and the indexed total from 62 entries (51 reproductions plus 11 source confirmations) to 69 findings (58 reproductions plus 11 source confirmations).
   - Rewords several labels and status lines: drops the lead count from the second sentence under `### Function verdicts`, drops "No" lead-total recap at the start of `## Source verification`, shortens "Reproduced live" and "Blocked by hardware or safety limits" to "Reproduced" and "Blocked", changes "live reproductions" and "entries" to "lab reproductions" and "findings", widens triage batches B5 to B9 into B5 to B12 while generalizing the pending review from the Opus model family to independent technical review, and deletes the paragraph attributing the pending retries to the 22 December provider outage and promising a later refresh.
   - Removes the collapsed `<details>` block listing rows the coverage collector did not count, adds a line stating that the collector reported 0 problems with its input records, and adds a note inside the collapsed "Models used at each step" block saying the collector groups the 27 pending leads into 12 retries without recording assigned models.
   - Adds a `## Companion notes and test results` section linking `xen-per-file-2026-12-notes.md` (including its `#tracker-corrections` anchor) and eight `proofs/xenproject__xen__*` READMEs, followed by a note that the AMD IOMMU MSI report was retired as a duplicate of Stefano Stabellini's 15 December 2026 `xen-devel` patch while noting that the patch does not cover the HPET path.

4. Not stated. The diff gives no rationale for why the excluded-rows disclosure and outage explanation were removed instead of updated, why the outcome and review labels were broadened, or why those specific eight proof pages were selected.

5. Before merging, I would check or ask the following:
   - Under `### Function verdicts`, removing the lead-count qualifier leaves the second sentence saying that verdicts count reports rather than functions, directly above two tables labeled `r44 verdict` and `r43 verdict` that do count functions (summing to the 1,024 functions with leads). That sentence needs to specify that it refers to lead or source verdicts, not the function tables immediately below it.
   - Because the patch deletes the collapsed note about excluded collector rows (`XV-R07`, `XV-015S`, and unlinked lab checks) and replaces it with a claim of zero input problems, I would ask for the collector run or artifact proving those exclusions were actually resolved rather than suppressed, and confirming all updated counts (including why a new same-family `needs-lab` entry, `V-001B-03`, appeared and where the 69-item index lives, since neither the collector nor the index is linked on this page).
   - Shortening "Reproduced live" to "Reproduced", "live reproductions" to "lab reproductions", and "Blocked by hardware or safety limits" to "Blocked" blurs evidence tiers that this repository normally keeps distinct. I would ask whether any of the six new `needs-lab` reproductions or the extra other-verdict reproduction were emulated or harness-only rather than live boots, and whether any of the 28 blocked items were blocked for reasons other than hardware or safety limits. Calling the non-deduplicated total "findings" instead of "entries" also weakens the distinction before the disclaimer sentence.
   - Removing the provider-outage paragraph leaves 27 pending lab retries with no visible explanation of why they are still pending or whether the snapshot will be refreshed again, while putting the 12-retry grouping inside a collapsed model-attribution block. I would also ask why triage batches B5 to B12 now say "independent technical review" instead of naming the blocked model family, and verify whether `S2` (`X44-0075-01`) is still unsent at 17:35 UTC.
   - The links in `## Companion notes and test results` all resolve (including `#tracker-corrections` and the `xen-devel` archive link, whose patch indeed touches only `update_intremap_entry_from_msi_msg()` and not `amd_setup_hpet_msi()`), but the repository has many other `proofs/xenproject__xen__*` directories and only two of the eight linked pages overlap with `xen-per-file-2026-12-notes.md`. I would ask what criterion selected these eight links, note that the closing sentence about retiring the AMD IOMMU MSI report does not explicitly connect back to the AMD IOMMU bullet above it, and check whether `proofs/xenproject__xen__amd-iommu-intremap-rid/README.md` should also mention that retirement so the two pages stay consistent.
   - On presentation and attribution: `V-001B-03` sits alone on the first row above two three-item rows in the `Same-family entries` table; removing the lead total from the start of `## Source verification` leaves the verdict table without a visible total row; and the unchanged `Models used at each step` table and bottom AI-assistance trailer should be checked to confirm they still accurately reflect who generated and reviewed this 17:35 UTC update and the new lab results behind it.

6. Sentences I skimmed or would have skipped:
   - "These results are not Qubes Security Bulletins or Xen Security Advisories."
   - "Reviewers redid the disagreements."
   - "The collector reported 0 problems with its input records."
   - "The collector keeps these first-pass variants because they have lab records."
   - "A replacement verification pass can list the same defect under another ID."
   - "It does not count distinct vulnerabilities or published reports."
   - "These test pages overlap with the notes and include earlier work."
   - "They are not an index of the 69 findings."
   - "The model records distinguish the family that did the work from the intended routing."
   - "The collector groups the 27 pending leads into 12 retries but does not record the assigned models."

7. There is no "Testing and verification" section in this diff. If a pull request carrying this patch included one, yes, I would open it: none of the updated audit counts, the disappearance of the previously excluded collector rows, the broadened outcome wording, or the link and render checks can be verified from the markdown diff alone.
