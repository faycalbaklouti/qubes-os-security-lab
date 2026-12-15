BLOCKING:
- Line 4, “106 patch targets” (W8, T7) | The slice names 105 repositories with patch counts and 31 individual files, before the Linux, QEMU and Xen groups. The stated total doesn't reconcile with those entries. | Explain what the 106 counts, or omit that number and retain the 31 unmatched files.
- Lines 98, 121–138, “full-tcb `17`”, “`S3-05-K3`”, “`h10-02`”, “`s1/0003` (one half)” (W1, T5) | These internal identifiers leave readers guessing which fixes were withheld. The [documentation norms](inputs/prose/DOCS.md#6-terminology) and `context.md` require reader-facing names. | Use descriptive links such as “viewer disconnect”, “PCI backend suspend” and “PV memory mapping race”. Keep identifiers in link targets.
- Line 139, “the MSI-X descriptor race ... were prepared” (T7) | Neither the linked [Xen re-check](../../../DOCS-PAGES/tracker/verification/xen-recheck-2026-12-12/README.md) nor the nine-patch test record identifies an MSI-X RFC. | Link the prepared RFC or remove it from this list.

NON-BLOCKING:
- Lines 95 and 107, “nobody uses the affected path” and “a report reaches nobody” (W4, T7) | Keep the observable facts: “Fetch has not worked since 2018, and the package isn't built for R4.3.” “The last commit was in November 2017, and issues have gone unanswered.”
- Line 125, “Dropped by review” (W2, T1) | Give the reason recorded in `not-sent-accounting-2026-12-12.md:37–38`: “Both failures are local to the guest.”

CHOICE: Keep the grouped lists and folded inventories rather than the old wide table. They preserve the reasons and evidence while remaining readable on phones, as [DOCS.md §3](inputs/prose/DOCS.md#3-markup-the-reviewers-check) recommends.

VERDICT: blocks submission
