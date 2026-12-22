# Coverage of the Xen audit

Readers need to see what the 22 December 2026 Xen review covered and which results still need work. Source confirmation, live reproduction, and the status of a report answer different questions.

Option 1 mirrors the exported ledger. It is easy to check against the inputs, but exposes internal references and lists more than a reader needs. Option 2 is a short status note. It reads quickly, but loses the counts by class and verdict. Option 3 uses compact tables in `docs/audits/xen-per-file-2026-12.md` with a separate reporting status table. It keeps the count breakdowns without listing unreported defects. Put the per-step model table in a fold before the one-sentence AI disclosure.

Choose option 3. The existing `README.md` section 3 index table is the right place for one row about the December Xen review. That leaves the ranked findings, dated changes and full-audit coverage ledger alone. The limits sections in `docs/audits/entry-points-2026-12-17.md` and `docs/audits/input-diversion-2026-12-18.md` are local precedents. QubesOS/qubes-doc#1728 is the external precedent for leading with information readers can use.

Record Xen 4.22.0-1 and Xen 4.19.6-9, both Xen source commits and both Qubes package commits. Keep the clean-row sample and the six same-family verdicts separate. The explicit brief asks for the six exception IDs and the two counting exceptions. Do not include internal IDs otherwise beyond the named S1/S2 and triage statuses.

The findings index counts 62 entries, not distinct vulnerabilities: 49 reproductions from the lab follow-up group, 2 from other verdicts, and 11 source confirmations. Explain why function and lead counts use different units. Keep calibration outside the production totals. The report is not an official Qubes Security Bulletin or Xen Security Advisory. Lab observations across either tree do not by themselves establish applicability to Qubes OS 4.3.

Link the public submissions index for GitHub issues and pull requests. Describe the Xen mail and publication states where the records verify them. Do not link directly to instructions for reproducing security issues. Run the Markdown checks, inspect the desktop and phone renders in both themes, and review the final two-file diff.
