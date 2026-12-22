# Xen audit snapshot refresh

Refresh `docs/audits/xen-per-file-2026-12.md` from the 17:35 UTC
collector snapshot on 22 December 2026. The page describes an earlier
snapshot on the same date and does not link the companion pages.

## Options

1. Update the counts in place. Keep scope, method and evidence limits.
   Add one section with plain link labels for the public notes and the
   standalone functional test results. Put the upstream duplicate
   attribution next to those links. This keeps coverage distinct from
   reporting and avoids copying test instructions or logs.
2. Replace the snapshot with a larger evidence table. This could show
   more about individual tests but would duplicate the linked pages,
   and could imply that those pages account for all findings.
3. Update counts only. This keeps the diff small but omits the public
   notes, test pages and duplicate attribution readers need.

Prefer option 1. The current page already separates source verdicts, lab
results and reporting. The companion notes and proof pages carry scope
and evidence limits themselves. Keep that same division of work.

## Checked facts

- Both collector formats count 1,226 verdicts and no second passes
  pending. The changed source row is 113 `needs-lab`, of which 106 used
  a different model family. Seven variants from replaced passes remain
  counted because they have lab records.
- Of 1,419 clean rows spot-checked, 1,411 agree and eight disagree.
- The collector records 55 reproduced, 28 blocked, three not reproduced,
  and 27 pending among `needs-lab`. Other verdicts add three reproduced
  and two blocked lab results. The 69 findings are 58 lab reproductions
  and 11 source confirmations, not distinct vulnerabilities.
- `problems` is empty. Say that this is the collector's record check,
  not a finding count or a claim that the audited code is problem-free.
- The 27 pending leads have 12 distinct retry assignments in the JSON.
  The JSON does not record the assigned model. Keep model details in the
  provenance fold and omit internal lane names and outage narration.
- Replace the old exclusion fold with a short note on the collector
  checks. The formerly ambiguous spot-check row is now counted; the
  courtesy cross-reference remains a note, not another verdict.
- Update all three verdict totals, the retained variant count and list,
  the lab and findings totals, and the reporting rows. Keep the sent and
  queued states separate. Note the newer triage records without treating
  a routing recommendation or a records check as a technical review.
- The tracker notes and eight functional test pages are on `main`.
  The upstream mail archive and the duplicate disposition agree that
  Stefano Stabellini's 15 December patch covers the MSI path only.
  Do not imply that it covers HPET or ships in Qubes OS.

Use relative links, with the notes at `xen-per-file-2026-12-notes.md`
and a plain list of `../../proofs/xenproject__xen__<topic>/README.md`
pages: `hvm-mtrr-save-slot0`, `x86emul-pextr-vpcmpestri`,
`amd-iommu-intremap-rid`, `xenconsoled-shared-ts-flag`,
`msix-pba-longs-bytes`, `hvm-pinned-cacheattr-flush-on-err`,
`hypfs-shared-path-buffer`, and `vchan-socket-proxy-read-size`.
The pages overlap and do not enumerate the collector findings.
Record the checked commits in the handoff. Cite the MSI patch at
`https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg01169.html`.

Render at desktop and phone widths in light and dark themes, and inspect
the expanded folds. Check links, style, and model disclosures, then
submit the exact one-file patch to the prose council. No new lab tests,
code changes, publication or upstream submission.
