# Council DOCS-PATCHES-1-A2-1, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut DOCS-PATCHES-1-A2-1.docs.patch: openai/gpt-6.3-astra | 37 cuts applied, 0 not found | - | - | 90 s |
| reader DOCS-PATCHES-1-A2-1.docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 51 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## DOCS-PATCHES-1-A2-1.docs.patch

Cut text: `/srv/lanes/council/DOCS-PATCHES-1-A2-1/round-2/cut-DOCS-PATCHES-1-A2-1.docs.patch` (37 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Every issue and pull request this audit opened, with its state today, is listed in [docs/submissions.md](../docs/submissions.md)." WITH "[docs/submissions.md](../docs/submissions.md) lists every issue and pull request this audit opened and its current state."
- REPLACE "Their old file names now hold a `WITHDRAWN` notice instead of a diff that applies." WITH "Their old files now contain a `WITHDRAWN` notice instead of a usable diff."
- REPLACE "Where the first patch had a bug, the folder has its `v2`." WITH "Buggy first versions have a `v2`."
- REPLACE "The evidence comes from containers, harnesses and builds, and nothing was installed in a live qube." WITH "Tests used containers, harnesses and builds only. Nothing was installed in a live qube."
- REPLACE "The evidence comes from harnesses and containers only, and nothing was installed in a live qube." WITH "Tests used only harnesses and containers. Nothing was installed in a live qube."
- REPLACE "The retractions concern the impact that was claimed, not the code." WITH "The retractions concern the claimed impact, not the code."
- REPLACE "[`third-pass/`](third-pass/README.md) has the third-pass table." WITH "[Third-pass table](third-pass/README.md)."
- REPLACE "[`fourth-pass/`](fourth-pass/README.md) has the fourth-pass table." WITH "[Fourth-pass table](fourth-pass/README.md)."
- REPLACE "The table above lists the later upstream pull requests for these fixes." WITH "See the table above for the later upstream pull requests."
- REPLACE "The tables below are the record of 2 December 2026." WITH "The tables reflect 2 December 2026."
- REPLACE "The second group of eight was withdrawn after the review of Trace 20 and of the QEMU patches." WITH "Eight more were withdrawn after review of Trace 20 and the QEMU patches."
- REPLACE "CI checks the SHA-256 of each archive, and the archives are not reformatted just to silence a warning." WITH "CI checks each archive's SHA-256."
- REPLACE "To check them yourself, run this in `patches/`:" WITH "To verify them, run in `patches/`:"
- DELETE "A withdrawal is not a new verified fix."
- REPLACE "Seven had new bugs that reviewers found, one was superseded by an upstream fix the same day, and one addressed a retracted claim." WITH "Reviewers found new bugs in seven. An upstream fix superseded one that day, and one addressed a retracted claim."
- REPLACE "The new clipboard time check of the first version used a 32-bit comparison." WITH "The first clipboard time check used a 32-bit comparison."
- REPLACE "The time check now works for any gap: it was tested across a 46.6-day gap and across the wrap of the X time." WITH "The time check now works for any gap. Tests covered a 46.6-day gap and X time wraparound."
- REPLACE "The first version shared its new limits on entries, data size and watches between the writes of a qube and the writes of dom0 itself." WITH "The first version counted qube and dom0 writes against the same entry, data size and watch limits."
- REPLACE "A qube that stops reading its replies gets no new message handled until it reads." WITH "The daemon stops handling new messages from a qube until it resumes reading replies."
- REPLACE "This folder has one backport for the 4.3 release line: two clipboard fixes for the GUI daemon, made for its tag v4.3.19." WITH "The sole 4.3 backport contains two clipboard fixes for GUI daemon v4.3.19."
- REPLACE "Fix the lifetime of clipboard requests, without the image clipboard parts, because 4.3 has no image clipboard." WITH "Fix clipboard request lifetime, excluding image support because 4.3 lacks it."
- REPLACE "This page records how the first versions of two dom0 admin patches were tested. They are `qubes-core-admin.patch` and `qubes-core-admin-linux.patch`." WITH "The two dom0 admin patches were `qubes-core-admin.patch` and `qubes-core-admin-linux.patch`."
- DELETE "This folder is a record of the fourth-pass patches as they stood on 2 December 2026."
- REPLACE "Every valid defect of this folder has a replacement patch in `verified/`." WITH "`verified/` has replacements for every valid defect here."
- REPLACE "These ten passed only a check that they apply on copied sources." WITH "All ten applied to copied sources."
- REPLACE "This folder is a record of the third-pass patches for Linux 6.18, Xen 4.19 and Qubes OS components, as they stood on 2 December 2026. They are `git format-patch` series." WITH "These `git format-patch` series cover Linux 6.18, Xen 4.19 and Qubes OS components."
- DELETE "Some of the issues behind this folder were also fixed upstream:"
- REPLACE "Some of the old diffs passed the checks below, but those checks don't establish a safe patch." WITH "Passing these checks didn't establish that a patch was safe."
- REPLACE "The strict build is still blocked." WITH "The strict build still fails."
- REPLACE "In Xen 4.19.6, `guest_physmap_add_page()` lives in `xen/arch/x86/mm/physmap.c`. Earlier Xen releases had it in `p2m.c`, before it was factored out." WITH "Xen moved `guest_physmap_add_page()` from `p2m.c` to `xen/arch/x86/mm/physmap.c` by 4.19.6."
- REPLACE "The patch changes `xen/arch/x86/mm/physmap.c`, and adds an `if ( !rc )` guard in `xen/common/grant_table.c` so that failed transfers don't publish `GTF_transfer_completed`." WITH "The `if ( !rc )` guard in `xen/common/grant_table.c` prevents failed transfers from publishing `GTF_transfer_completed`."
- REPLACE "The third pass left the second-pass patch files in `patches/*.patch`, the advisories, the traces and the live Qubes VM state unchanged." WITH "The third pass changed no `patches/*.patch` files, advisories, traces or live Qubes VM state."
- REPLACE "What went upstream, with its state today, is listed in [docs/submissions.md](../../docs/submissions.md)." WITH "[docs/submissions.md](../../docs/submissions.md) lists upstream submissions and their current state."
- REPLACE "Separate folders and `.diff` files keep the `.patch` totals fixed and prevent double counting:" WITH "Separate folders and `.diff` files prevent double counting in the `.patch` totals:"
- REPLACE "When you apply them yourself, two kinds of repository need an option:" WITH "Two cases need an extra option:"
- REPLACE "The patches were reviewed over several rounds by models of more than one family." WITH "Models from multiple families reviewed the patches over several rounds."
- REPLACE "All Bedrock outages and output-filter blocks of providers on other waves are recorded as incomplete, not counted as a completed Fable sign-off." WITH "On other waves, Bedrock outages and provider output filters left Fable reviews incomplete."

### Reader

1. This is a guide to the audit’s patch archive. It tells readers which patches to use, which were withdrawn, what testing supports each set, and which fixes have since reached upstream.

2. Someone looking for a fix can mistake an obsolete or unsafe patch for a usable one. Some withdrawn patches introduce regressions, and some historical tests passed without exercising the actual fix. The old index also gives inconsistent patch counts and outdated upstream status.

3. It separates current patches from historical ones, updates the counts and issue status, and explains the withdrawals. It adds a command to verify the archived originals and gives instructions for choosing patches that match the installed version.

4. Keeping the old files and links preserves the audit history. Separating them from the replacements lets readers find a current fix without treating an old test result as evidence that the fix works.

5. I’d check three things before merging:
   - Does the claim that every patch passes `git am --whitespace=error` hold for the three packaging patches that require `--whitespace=nowarn`?
   - Do the review records cover all 19 P1 and 20 P3 files? The review breakdown gives 18 for one P1 reviewer and 18 for the P3 round it describes.
   - Which fixes were actually available on 2 December? The withdrawal tables say they reflect that date but include later upstream results alongside statements such as “There is no working kernel fix.”

6. I skimmed the following sentences, mostly because they repeat information available elsewhere on the same pages:

   > The subfolders are `s1-xen-boot`, `s2-qemu-stubdom`, `s3-linux-kernel`, `s4-dom0-wm-gui`, `s5-admin-salt-ansible-aem`, `s6-ipc-unpacker-usb-auth`, `s7-windows-tools-pvdrivers` and `s8-whonix-kicksecure` (ledgers and reviews).

   > They include the 5 December 2026 rebases onto `origin/HEAD` and the `mypy`, `black` and dry-run fixups.

   > The series include the 5 December 2026 refreshes of `onion-grater` and `qubes-whonix`.

   > That folder has 405 verified patch files in all, `post-saturation/` included.

   > That folder has 405 verified patch files in all, `post-saturation/` and `expansion/` included.

   > The non-blocking review notes on `verify_hdr()` in the `qubesdb` `s6` file and on the `%files` of `rpm_spec/core-dom0.spec.in` were resolved on 9 December 2026.

   I also skimmed the repeated page credits after their first appearance:

   > Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

   > Written with AI assistance.

7. There’s no “Testing and verification” section to open. I’d open “Reviewers, rounds and results for each batch” to reconcile the review counts. For evidence that a particular fix works, I’d go directly to its linked test logs or live trace.
