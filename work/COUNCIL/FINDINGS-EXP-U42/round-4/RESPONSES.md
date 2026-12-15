# Responses to council FINDINGS-EXP-U42, round 4 (prose)

Round 4 had two valid critiques: `openai/gpt-6.3-astra` (5 blocking points, "blocks submission") and `ai-gateway/gemini/gemini-4-carbon` (no blocking point, "ready after the non-blocking changes"). `ai-gateway/gemini/gemini-4-neon` returned only its opening routing line. The revision was made on 15 December 2026 by the lane on Claude Opus 5.5. Outcome key: fixed (changed in the page named, with the evidence checked), rejected (with the reason).

## GPT 6.3 Astra, blocking

1. Image builder, "it reports no error". Fixed. The run did end with exit code 127, from the missing `tree`. The lead of the image builder page now says "no step reports that the file is missing", and the audit page section 3 says the same. The page body already said that exit code 0 on a host with `tree` is read from the trace, not run.
2. Install page, `bootctl update`. Fixed. `wave5.log` line 22 is `Failed to open "/boot/loader/entries.srel" for writing: No such file or directory` and line 23 `BOOTCTL_UPDATE_RC=1`. The loader listing at lines 56 to 58 comes from the next command, `bootctl status` (`scripts/wave5-v2.sh`, line 110). The table row now names both commands in order, quotes the error and says the planted files were unchanged afterwards: the ESP listing after the kernel update in the same log shows them with their planting time, 16:50, and no new loader file. The sentence predicting that `systemd-boot-update.service` would fail at boot is gone; the page now says the run doesn't show whether the planted files caused the failure, because no run without them was made. On the audit page, the observation row and the row in "Claims the logs don't support" say the same.
3. GRUB stub check, "`0` means the stub is the one the installer wrote". Fixed. It now reads "`0` means the stub lacks the option, as the installer writes it. `1` means the option is there, as the GRUB package writes it or as someone added it by hand."
4. "So nothing in them calls it yet". Fixed on the audit page and the `pecheck` page. The search looked for the name, so both now say that none of the other repositories calls the tool by that name.
5. S3 page, "Every other run of the audit passes `disable_s3=1`, and dom0 boots". Fixed. Both boot scripts default to `S3=off`, and only runs 06 and 18 set `S3=on` (`wave4a.sh` line 20, `wave7-xenspec.sh` line 119), so the first half holds; the second half didn't, because runs 15 and 16 stop before dom0 by design. The page now says "With that option the installed system starts dom0 through its normal boot entry, as in the update test of the install folder."

## GPT 6.3 Astra, non-blocking

6. Audit overview: move the component inventory out of the lead, and reword the verifier sentence. Lead fixed together with point 15 below. The verifier sentence stays: the same paragraph already says "It didn't repeat the boot runs", and the suggested "agreed with all six classifications" would drop that the verifier also re-ran two `pecheck` cases and read the stub on bare metal.
7. Install page, "All other proof folders of the audit use this install". Fixed: "The other boot tests of the audit use this install and the helper scripts kept here." The title keeps "the checks that found nothing", which is what that section holds.
8. Rerun pages lead with history. Fixed on all three: each lead now states the result first, then what differed from the first proof.
9. Parent READMEs, "The three arms were repeated". Fixed in the dracut parent ("The before, after and reverted runs gave the same result ..."), and "arm" is now "run" everywhere on the new pages (the audit page, `uefi-nvme-rerun/`, `r4.3.2-dom0/`, the custom directory page). The changed "Not covered" bullet in the kernel-install parent stays as it is.
10. GRUB entry page, "That Xen received the dom0 options follows from the Xen loader code". Fixed: "By the Xen loader code, Xen got the dom0 options, but the run itself didn't show that." `qubes-issues#8206` stays plain text.
11. Signing service heading and "right by luck". Fixed: the heading is "Which builds use this service", and the audit page says "With the default directory, the fallback in the script copies to the right place."
12. Prefer links over duplicate excerpts, for example the seven `pecheck` cases. Rejected for that page: the table gives each mutation in words, and the excerpt below it is the only place that shows the messages with which the prototype rejects M1 to M4. Neither repeats the other.
13. Spot-checks. Noted: all eight matched.
14. CHOICE, describe the two installer changes as untested proposals. Fixed: the bullet now opens "A fix. None was written or tested."

## Gemini 4 Carbon, non-blocking

15. Audit lead: eight sentences, finding 5's earlier entry explained three times. Fixed. The lead is now four sentences: the verdict, the count of new bugs, the scope in one sentence, and the extra parts of the audit. Finding 5's earlier entry is only in the findings table and section 5.
16. Glossary terms. Fixed: "start the virtual machine" in the install page's Files table; "a named disposable" for what `uuid-exposure.sh` creates with `qvm-create --class DispVM` (line 25), on the audit page and the GRUB stub page.
17. More than two identifiers in a sentence. Fixed for the sentences named: the base file and the shipped binaries on the `pecheck` page, the BIOS install on the install page, and step 1 of Reproduce on the GRUB entry page (now two sentences). Other W11 warnings stay where the reader has to find or type the exact path, package or command; `SUMMARY.md` of the lane says so.
18. `'s` on files, menus, packages and folders. Fixed in every case named, and in the same pattern elsewhere on the new pages: "the GRUB menu on the ISO", "the `/ks.cfg` on the stick", "the `%pre` script on the stick", "the default entry of the menu", "laid out like the one the package builds", "the UEFI path of the ISO", "the EFI files on the ISO", "the `grub.cfg` on the stick" and "on the disk" in the GRUB stub table, "in the `scripts/` folder there", "the patch of the parent folder".
19. Cross-folder file names as bare code spans. Fixed: on the image builder page and the Secure Boot page, `wave6.log` and `wave6-v3.sh` are now links into the GRUB entry folder.
20. CHOICE, the first fix for R4.3 with patch 0279. Noted: the page already calls the first the smaller change for R4.3 and says that 0279 belongs with either fix.

## Diff size

Markdown only, against the base (`git apply --numstat` on the round-4 input, `git diff --numstat` on the tree): 16 files, 1,193 insertions and 1 deletion before this revision, and the same after it. The revision rewords lines and adds none.
