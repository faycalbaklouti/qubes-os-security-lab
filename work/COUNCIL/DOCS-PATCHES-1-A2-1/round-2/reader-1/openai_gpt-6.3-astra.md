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
