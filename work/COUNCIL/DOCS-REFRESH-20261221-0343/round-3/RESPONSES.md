# DOCS-REFRESH-20261221-0343, round 3: responses

Author: Claude Opus 5.5. Critic (cut and reader): GPT 6.3 Astra. Result: clean, 0 open reader points. This is the last round; `git diff --shortstat` before and after: 14 files changed, 56 insertions(+), 42 deletions(-).

## Cuts

All 6 cuts taken as written:

1. README 1a step 2: "On 21 December 2026, GUI daemon 4.3.21 (QSB-132) was still only in `current-testing` and `security-testing`."
2. 01-HIGH and 06-MEDIUM: "The newer kernels 6.18.68-1, 7.3.9-1 and 6.12.122-1 reached stable `current` on 20 December 2026. A normal dom0 update now installs the fix."
3. Folder 01 index, rows 01 and 06: "Fixed kernels for all three series, including `6.18.68-1`, reached stable on 20 December 2026."
4. Advisory 37: "The fix was backported to 4.20 and 4.22. As of 21 December 2026, 4.19 (the R4.3 base) still lacked it."
5. UPSTREAM-STATUS, XSA-537 and XSA-538 rows: "Xen 4.19.6-9 reached R4.3 stable on 20 December."
6. WORKAROUNDS §26: "The rebuilt `qubes-vm-gui` 4.3.22-1 reached R4.3 `current-testing`."

council.py applies each cut to the first match only (`str.replace(old, new, 1)`). Cuts 2, 3 and 5 each name two places in their reason ("both kernel advisories", "both index rows", "both XSA entries"), and the same sentence stands in both. So docs.patch applies them to both places. That is the only difference between docs.patch and `cut-docs.round3.patch` apart from the `index` lines; without it the two kernel advisories, the two index rows and the two XSA rows would word the same fact differently.

## Reader questions (answer 5)

- "Does 'or newer in the same series' include 6.18.67? The netback advisory says that upstream release lacked both fixes." No Qubes package 6.18.67 exists: the R4.3 dom0 repositories go from 6.18.66-2 to 6.18.68-1, from 7.3.7-2 to 7.3.9-1 and from 6.12.120-2 to 6.12.122-1 (listings of `current`, `current-testing` and `security-testing`, about 03:50 UTC). Every Qubes package newer than the QSB-129 ones has both fixes. The advisory's 6.18.67 remark is about upstream tags, not packages. No edit.
- "Check that the renamed workaround heading preserves existing links." It does: the heading keeps its old anchor `xen-and-kernel-advisories-without-a-fix-in-the-stable-qubes-os-43-updates` in an `<a id>`, the same way older headings on that page do, and no page in the tracker links to it (`git grep`).
- "Ask for an Arch template update test with 4.3.22-1." Not run in this lane; listed as a follow-up for the orchestrator. The pages say no update was tested with it.

## Sentences the reader would skim (answer 6)

All five are older, dated records that back a log link or date the page's claims, and none is new text of this refresh except the added check time: kept. The list of GitHub check times on UPSTREAM-STATUS stays a follow-up for a rewrite of that page's opening.

## Answer 7

Not applicable: tracker documentation has no Testing and verification fold.

No edit after this round other than the second-place application of cuts 2, 3 and 5 described above.
