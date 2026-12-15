# Responses to council FINDINGS-EXP-U42, round 6 (prose)

Round 6 had three valid critiques: `openai/gpt-6.3-astra` (3 blocking points), `ai-gateway/gemini/gemini-4-neon` and `ai-gateway/gemini/gemini-4-carbon` (none, both "ready after the non-blocking changes"). The revision was made on 15 December 2026 by the lane on Claude Opus 5.5.

## GPT 6.3 Astra, blocking

1. "It helps on every UEFI install" and "only the random UUID keeps the stick from supplying the boot menu" leave out the disk-order condition. Fixed on the GRUB stub page ("the option makes GRUB refuse the stick: it did so in runs 15C-1a and 15C-1b. Without the option, the stick supplies the boot menu if it carries the UUID and GRUB finds it before the internal disk, as it did in every run here"), in its "Why this is `bug`" paragraph ("and GRUB finding the stick first"), and in section 1 of the audit page.
2. "Installed from the same ISO" and "the same ESP layout" for the bare-metal machine. Fixed. Its log records the release, the firmware mode, three packages and the `EFI/qubes/` directory only. Both pages now say "a bare-metal Qubes OS 4.3.2 UEFI install has the same stub", and the install page adds that only that directory was listed.
3. The Secure Boot title states a result that was shown only for the image with an empty config. Fixed: the title is now "with an empty config, the boot options come from the firmware entry", the lead says "Built with an empty config, as the package builds it, the image then takes the command lines ...", and the observation row on the audit page carries the same condition. The untested combination stays in "Not tested".

## GPT 6.3 Astra, non-blocking

4. Runs 15C-3a and 15C-3b, "before the passphrase prompt". Fixed: "Both serial logs end at `about to get started...`, where the runs stopped."
5. Heavy subject in sentence 1 of the OEMDRV rerun page. Fixed: "The R4.3.2 installer runs a kickstart file from a USB stick as root without asking, if the filesystem on the stick is labelled `OEMDRV`."
6. "Refuted none and changed no verdict". Fixed: "It confirmed all six findings and changed no verdict."
7. The custom directory page, "strips `File(` and `xen.efi)`". Fixed: "The script expects the format that older efibootmgr versions print, `File(\EFI\qubes-direct\xen.efi)`, and strips the wrapper around the directory." The example stays.
8. The audit page and the install page put the document before the result. Fixed: the audit lead opens "The audit found six bugs in UEFI installs of Qubes OS 4.3.2", and the install lead opens "The R4.3.2 installer sets up a GRUB boot chain on a UEFI disk". "No user has reported them" is now "the duplicate searches of the audit found no report of them by users". The audit section is now "Checks that found no new bug", its ESP bullet says that one error of `bootctl update` stays unexplained, and "All of these are recorded in the install folder" is now "All but the last". The install page title and heading say "found no new bug" instead of "found nothing", for the same reason.
9. The LVM parent paragraph sounds as if all three outcomes were identical. Fixed: "A rerun on a dom0 installed from the R4.3.2 ISO in UEFI mode on an NVMe disk reproduced the before, after and reverted results above."
10. Missing artifacts should be named in the setup, not only under Files. Fixed: the NVMe rerun page now says beside the test disk that its static `init` binary isn't published, and the OEMDRV rerun page says in its Setup table that the images of the two sticks weren't kept.
11. "So there is no attacker here" on the signing service page. Fixed: "The input comes from the build of Qubes OS itself, and this test showed truncation, not a security impact."
12. The image builder page should show that run 16D reached dom0. Fixed: after the serial excerpt it now says that the run log records `RESULT DOM0_UP after 84s` and that `xl info` in that dom0 reports Xen 4.19.6 (`wave6.log`, lines 252 and 264).
13. `pecheck` page, "none of the others calls it by that name" and "behind the second column". Fixed: "the search found no reference to it in the others", and "behind the prototype column" (the second column of that table is the stock build). The audit page now says only that the search found the name in the tool's own repository.
14. "No real firmware booted any of the test disks" conflicts with OVMF being UEFI firmware. Fixed: "no test disk was booted on physical hardware".
15. Evidence placement, credits, round-5 points 11 and 12, the spot-checks and the CHOICE. Noted; no change needed.

## Gemini 4 Neon, non-blocking

16. Round-5 fixes and the two kept points. Noted.
17. Link `qubes-issues#8206`. Kept as plain text. The tracker's commit gate runs `verification/maintainer-triage/test_index.py`, which still asserts that every linked qubes-issues number, proof folders included, is in the hand-kept inventory (`self.assertEqual(linked_issue_numbers(), EXPECTED)`). The newest tracker commit `2762b6c6` relaxed only `check_index.py` for proof folders. A link would fail the gate's pytest step; plain text keeps both checks passing and leaves the shared inventory to its owners.
18. Heavy subjects in sentence 1. Fixed on the audit page (point 8), the GRUB entry page ("Qubes generates a GRUB menu entry for its unified Xen image, and that entry doesn't boot dom0."), the OEMDRV rerun page (point 5) and the kernel-install rerun page (point 23).
19. Style-checker notes, spot-checks and CHOICE. Noted.

## Gemini 4 Carbon, non-blocking

20. Round-5 fixes, scope, threat-model placement and spot-checks. Noted.
21. `pecheck` page, line 52: the log globs after the error message. Fixed: removed; the Files table lists both.
22. `pecheck` page, line 3: "from `qubes-pecheck`". Fixed: removed; the Setup table names the repository and commit.
23. The kernel-install rerun lead. Fixed: "A dom0 installed from the R4.3.2 ISO keeps booting the old kernel after a kernel update when the firmware starts `xen.efi` directly. The kernel-install plugin exits 0 without adding the new kernel to `xen.cfg`."
24. CHOICE. Noted: it matches the page.

## Diff size

Markdown only, against the base (`git diff --numstat`): 16 files, 1,193 insertions and 1 deletion before this revision, and 1,195 insertions and 1 deletion after it. The two new lines are the 16D sentence of point 12 and the blank line before it; the other changes reword lines, add one sentence (point 10, NVMe page) and move one (point 10, OEMDRV page).
