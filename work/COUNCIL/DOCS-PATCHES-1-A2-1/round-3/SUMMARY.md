# Council DOCS-PATCHES-1-A2-1, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut DOCS-PATCHES-1-A2-1.docs.patch: openai/gpt-6.3-astra | 31 cuts applied, 0 not found | - | - | 125 s |
| reader DOCS-PATCHES-1-A2-1.docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 59 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## DOCS-PATCHES-1-A2-1.docs.patch

Cut text: `/srv/lanes/council/DOCS-PATCHES-1-A2-1/round-3/cut-DOCS-PATCHES-1-A2-1.docs.patch` (31 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This folder holds the audit patches and their test notes. The current patches are in" WITH "Current audit patches and test notes are in"
- REPLACE "is the index of all 405 verified patch files" WITH "indexes all 405 verified patch files"
- REPLACE "Their fixes are open pull requests, in the same order:" WITH "Open fixes, in order:"
- REPLACE "were closed without being merged." WITH "were closed unmerged."
- REPLACE "lists the 18 withdrawn diffs with the reason for each and the SHA-256 digests of their archived copies." WITH "lists the 18 withdrawn diffs, their withdrawal reasons and their archived SHA-256 digests."
- REPLACE "The reasons in the tables below are the record of 2 December 2026. The sentences in them that start with a later date give the state since then." WITH "The tables record the reasons as of 2 December 2026. Later updates are dated."
- REPLACE "A spinlock added to `xenvif_mcast_match()` is never unlocked, so it would deadlock." WITH "`xenvif_mcast_match()` would deadlock because it never releases the added spinlock."
- REPLACE "The checks of the property type, format and item count are missing." WITH "It doesn't check the property type, format or item count."
- REPLACE "CI checks the SHA-256 of each archive, and the archives are not reformatted just to silence a warning." WITH "CI checks each archive's SHA-256."
- REPLACE "An unsafe patch can apply, and can even pass a narrowly mocked test." WITH "An unsafe patch can apply and pass a narrow mock test."
- REPLACE "Once the last clipboard use was more than about 24.9 days old, every copy and paste was refused." WITH "After about 24.9 days without clipboard use, all copies and pastes failed."
- REPLACE "The patch is rebuilt as 13 commits with one change each." WITH "The rebuilt patch has 13 commits, one change each."
- REPLACE "The patch is rebuilt as 8 commits with one change each." WITH "The rebuilt patch has 8 commits, one change each."
- REPLACE "The limit sizes themselves were not reviewed." WITH "The limit sizes were not reviewed."
- REPLACE "This page records how the first versions of two dom0 admin patches were tested. They are `qubes-core-admin.patch` and `qubes-core-admin-linux.patch`." WITH "These tests cover the first versions of the dom0 patches `qubes-core-admin.patch` and `qubes-core-admin-linux.patch`."
- DELETE "This folder is a record of the fourth-pass patches as they stood on 2 December 2026."
- REPLACE "These ten passed only a check that they apply on copied sources." WITH "All ten applied to copied sources."
- REPLACE "Fails the quality bar: it deletes `common.h`, deadlocks a reader and fails the reported headroom guard." WITH "Deletes `common.h`, deadlocks a reader and fails the reported headroom guard."
- REPLACE "This folder is a record of the third-pass patches for Linux 6.18, Xen 4.19 and Qubes OS components, as they stood on 2 December 2026. They are `git format-patch` series." WITH "These `git format-patch` series target Linux 6.18, Xen 4.19 and Qubes OS components."
- REPLACE "Some of the issues behind this folder were also fixed upstream:" WITH "Upstream fixes:"
- DELETE "Patches 03, 04, 05 and 08 are withdrawn, and the strict full-source build of patch 06 still fails."
- REPLACE "The old pass of its mock unit tests doesn't prove a safe real restore or template update." WITH "Passing mock tests didn't establish that real restores or template updates were safe."
- REPLACE "The strict build still fails. The published `qdb_leak_e2e.c` used to print the leaked bytes but exit `0`, and now it fails on leaked bytes." WITH "The published `qdb_leak_e2e.c` now fails on leaked bytes instead of printing them and exiting `0`."
- REPLACE "The third pass left the second-pass patch files in `patches/*.patch`, the advisories, the traces and the live Qubes VM state unchanged." WITH "The third pass changed no `patches/*.patch` files, advisories, traces or live Qubes VM state."
- REPLACE "The traces below document live runs of some patches on Qubes OS 4.3.2." WITH "The traces show live Qubes OS 4.3.2 runs for some patches."
- REPLACE "When you apply them yourself, two kinds of repository need an option:" WITH "Two cases need extra options:"
- REPLACE "That is an apply-only check, and they were not rebased." WITH "Only applicability was checked. None were rebased."
- REPLACE "The upstream suite gives 422 passed and 1 skipped, and 80 of 80 lab regression tests pass, 50 of which fail without the patches." WITH "Upstream: 422 passed, 1 skipped. All 80 lab regression tests pass; 50 fail without the patches."
- REPLACE "The dual review by `claude-fable-5-2` and `gemini-4-carbon` was completed on 6 to 9 December 2026 for these post-saturation batches:" WITH "`claude-fable-5-2` and `gemini-4-carbon` completed these post-saturation reviews on 6 to 9 December 2026:"
- REPLACE "P5 and P6, plus 4 earlier `lane7` regression harnesses." WITH "P5 and P6, plus 4 earlier regression harnesses."
- REPLACE "All Bedrock outages and output-filter blocks of providers on other waves are recorded as incomplete, not counted as a completed Fable sign-off." WITH "Other rounds blocked by outages or output filters count as incomplete, not as Fable sign-off."

### Reader

1. This reorganizes the Qubes security audit’s patch archive so readers can find replacement patches, see which fixes shipped upstream and understand what was tested. It also explains why 18 older bundles were withdrawn and which historical test results no longer count as evidence.

2. Someone choosing a patch can mistake a successful dry run or mock test for proof that the patch works. Some older bundles break builds, introduce deadlocks or allow a failed authorization check to succeed. The old index also gives conflicting patch counts.

3. It rewrites seven documentation files, updates patch counts and issue status, and separates current patches from historical ones. It adds instructions for choosing patches by upstream version, applying dependencies in order and avoiding duplicate fixes. It changes no patch code.

4. Keeping the old links and archived originals preserves the audit history. Putting the warnings, replacements and limits of the evidence alongside them helps readers decide which patches they can use.

5. I’d check three things before merging:
   - The verified index says every patch passes `git am --whitespace=error`, then tells readers to use `--whitespace=nowarn` for three patches. Which claim applies to those three?
   - The index says builds suppressed no warnings, but the kernel section lists `-Wno-unused-parameter`. Does the claim exclude those builds?
   - Do the review records cover all 94 post-saturation files? The inventory lists 19 Xen and 20 QEMU files, but some review totals cover only 18 of each.

6. I would have skimmed these sentences, mostly because they repeat information elsewhere:

   - “Older passes remain here to preserve links and history.”
   - “Buggy first versions have a `v2`.”
   - “Live and nested-Xen runs after the fixes are in Traces 26 to 56.”
   - “That folder has 405 verified patch files in all, `post-saturation/` included.”
   - “That folder has 405 verified patch files in all, `post-saturation/` and `expansion/` included.”
   - “A withdrawal is not a new verified fix.”
   - “All are fixed (evidence).”
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There’s no “Testing and verification” fold in the supplied text. I’d open “Reviewers, rounds and results for each batch” to reconcile the review totals with the inventory. For test coverage, I’d go straight to “How the patches were built and tested” and the linked traces.
