BLOCKING: none

NON-BLOCKING:
- protect-backup-restore-tags, Result: “On a refusal it returns an empty reply (`stdout=b''`).” (S3, T7). The trace records the caller’s output. The rewrite attributes that output to `qubesd`, which the original sentence did not establish. [Security-writing norms, §4](../inputs/prose/SECURITY-WRITING.md#4-impact-scaled-to-severity) | “On refusal, the caller received an empty reply (`stdout=b''`).”
- hvm-stubdom-netvm-change-v2, Environment: “The dom0 `boot_id` was `f84f3606-23d9-4298-9799-d26ae361463e` for every run below.” (T2). The live results now precede this section. [Documentation norms, §2](../inputs/prose/DOCS.md#2-page-structure) | Replace “for every run below” with “for every live run.”

CHOICE: Keep the result-first layout, narrow tables, linked logs and folded historical results. The seven phone renders show readable comparisons without horizontal clipping. The corrected HVM packet range accounts for both the 28-packet window and the disconnected window. Keep the withdrawn report and superseded fix visibly marked rather than dropping their evidence. These choices follow [DOCS.md §§2–3](../inputs/prose/DOCS.md#2-page-structure) and [SECURITY-WRITING.md §4](../inputs/prose/SECURITY-WRITING.md#4-impact-scaled-to-severity).

VERDICT: ready after the non-blocking changes
