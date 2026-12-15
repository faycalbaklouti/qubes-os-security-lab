# DOCS-PROOFS-03, round 2 (prose): answers to every point

Author of the revision: Claude Opus 5.5 (the writer gate moved the lane from Claude Fable 5.2 to Claude Opus 5.5 on 15 Dec; Fable 5.2 wrote the first eleven pages in round 1). Critics: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon. The fourth slot, Claude Fable 5.2, answered as Claude Opus 5.5 and failed, so it counts as not done.

`git diff --shortstat` against the base: before this round 26 files, +2533 -975; after it 26 files, +2647 -976. The diff grew because of what the critics asked for: command blocks restored, folds added, and package, key and mutant lists moved from dense sentences into small tables.

Checks after the revision, on all 26 pages: every fenced block of the old pages is still on its page byte for byte (factcheck.py, 0 blocks missing); `render_md.py --check` reports 0 errors; every table fits at 390 px (phone.py); `style-check --kind issue` reports 0 warnings, and every FAIL is a lab name inside a verbatim log block or a published log file name in a link target.

## GPT 6.3 Astra

Blocking

1. #1000: "the first three rows hold for both disposables". Fixed: "The first two rows hold for both disposables ... The rule in the firewall qube and the pings are those of the named disposable."
2. #1007: "byte for byte the same" included the header. Fixed: "the tar stream after the file header stayed byte for byte the same". The method section keeps why the header differs (the PID of the writer in the member name).
3. #1006 latency page: a mean turned into a bound, and "0.8-3" left out 3.2. Fixed: "So on `main` the next update comes soon: in this run 0.002 to 0.159 s after each raise. In the run of `8cedad9` the mean wait from a random moment was 0.090 and 0.126 s." The range is now "0.8-3.2 updates per second here".
4. Both #1006 pages: target change written as memory reaching the qube, and the lock exception lost. Fixed. The #1006 lead says the memory target passed the old maximum. The table row is now "target passed 2000 MiB after", and its definition says the memory target. "Picked up 2.3-2.5 s late" became "the memory target still passed the old maximum 2.3-2.5 s after the raise". The open-point section keeps "In 3 of the 8 raises with the pull request, a qube that was starting also held the lock and delayed the balance further." On the latency page "applied the new maximum at once" became "used the new maximum".
5. xen-efi: an inferred reboot shown as a result. Fixed: the cell says "not run, 6.11.4 still default". The lead says "the next boot will still use the old kernel", a consequence of `default=` still naming 6.11.4, and the result text keeps "That reboot was not run."
6. 255-uki and the dracut page imply that the signed image was tested. Fixed. 255-uki: "That no-hostonly initramfs was extracted from an unsigned unified image and booted under BIOS. A signed unified image under UEFI remains untested." The dracut page: "tests one answer to that: a no-hostonly initramfs extracted from an unsigned unified image, booted under BIOS. The signed image under UEFI remains untested there". Both pages now also say that the commit of the pull request was replaced on 15 Dec 2026 by `42fdf229`, and link its own record (source: JUDGE-QUEUE done/REV-255-UKI-revision.md, posted 11:09Z).
7. 255-uki: "LUKS-on-LVM". Fixed: "default LVM-on-LUKS root", and the environment fold says "`sda3` is LUKS2 and holds the volume group `qubes_dom0`".
8. apt-partial: the fix commit named as the failing baseline. Fixed: "The 2 new regression tests fail on unpatched `main` at `f2120f69f8fa`, but that run isn't in the published log. With the fix at `97f30ff0e2d5`, the unit tests in `vmupdate/tests` give 47 passed."
9. #1010: an untested prerequisite in the lead. Fixed: "In this test dom0 set the feature on a management qube, which then created an app qube." The self-set case is under Not covered with its reason, and the consistency-fix qualification sits next to the result.
10. Commands dropped or changed. Fixed. The recorded commands are back verbatim, in text blocks or inline where they are one line: 9323 (`qvm-firewall <vm> add --before=0 accept proto=tcp dst6=::/0`), qvm-device (the frontend and backend commands and the six other listings), vm-klass-dom0 (both removals, `echo y |` included, as [scripts/s10926.sh] runs them), 250 (`qubes-vm-update --targets ... --force-update`), 1005 (both `qvm-run` commands), 1006 (`qvm-prefs e2e-l1-m4 maxmem 4000`), 1010 (the feature values, the policy line and the creation command). factcheck.py compared every code span of the old pages with the new ones. What is still reported is a deliberate change listed per page in SUMMARY.md: a lab name replaced by a role, a glob replaced by links to each file, a date range written out.
11. Raw logs far from the lead, long excerpts unfolded. Fixed: every page has a "Raw logs" line right under its lead and status. Excerpts are now folded with summaries that name the outcome on 9323, #8188 and #546 (qvm-template), the draft matrix on 254, and the analysis files on the latency page. The two #1000 excerpts stay visible: they are the decisive lines (rules after the restart, the rule in the firewall qube, the ping counts), 13 lines each.

Non-blocking

12. Short link labels in Files tables. Accepted: patch files are linked as "the patch"; the 7000 table has one row per log with what it holds; serial logs on the dracut pages are grouped as run 1, 2, 3 (run A, B, C); xen-efi lists the patch and traces.md. All tables fit at 390 px.
13. Latency page title and opening. Accepted: title "Why a raised maximum applies later with the pull request"; "This record traces why" is gone, and so is the repeated tracker path.
14. Long subjects in leads. Accepted: 545 "Restore verification accepts two kinds of damaged backup", pool-ephemeral-volatile "The Python client says that every storage pool encrypts ...", qvm-template "A malicious template package can truncate a dom0 file ...", 1000 "A disposable loses its firewall rules when qubesd restarts ...".
15. qvm-template "Real templates are not affected". Accepted: "The five template packages checked contain only regular files and directories, so the new check doesn't refuse them."
16. Repeated disposition on three pages. Accepted in part. template-download-overrun: "This page records a check of the current code only" is gone, and the 64 MiB tmpfs is in the lead. receive-updates-lock names the tmpfs in the result. vmupdate-cleanup keeps "The impact is low.": it is the verdict of the record, and the brief keeps verdicts. The qubes-devel link stays.
17. 250, 251, 253 wording. Accepted: "Invalid progress values"; "dom0 hides only the last PCI device when the kernel command line repeats the option that hides devices"; "The test covered the running dom0 only."
18. 254 case definitions apart from the results; "J1 to J4". Accepted: each case and what the UpdateVM sends is now in the first column of the main table, the draft matrix is folded with a summary that names its outcome, and the text says "J1, J2, J3, J4 and U". The headers are "PR" and "Main" so that the table fits a phone, and a sentence above says what they are.
19. 7000 "#805" heading. Accepted: the column is "#805 with settle", and the failure of the unmodified test_003 is stated right above the table.
20. Terms. Accepted: 1005 says "original revision" and "merged revision" (traces.md calls them "original" and "current"; the current head `5e6c1d25` was merged); 1006 says "first revision"; vm-klass-dom0 "interface qube"; the latency page "qube start".
21. Submission history interrupting the result. Accepted: on 9323 and #8188 the patch and the stop of non-security submissions moved into a section below the result; apt-partial has a Status section at the end. The model lines stay.

CHOICE: "not postponed" over "at once" is what both #1006 pages say.

## Gemini 4 Neon

Blocking

22. #1000 "first three rows". Fixed, as point 1.
23. xen-efi "old kernel" cell. Fixed, as point 5.
24. #1006: `rec.py` not linked, raw/ described with globs. Fixed: "What was run" links [rec.py] in the folder of the follow-up record and says that it is published there; the Files table has a row for it and links churn.py, count.py, hold.py, raise.py and run-1006.sh one by one.
25. W11, W12 and S6 on six pages. Fixed: style-check now reports 0 warnings on all 26 pages (45 W11 before). 254: the possessives on programs, files and branches are rewritten ("dnf in the UpdateVM", "the keys in that file", "qubes-receive-updates is byte-identical in stock and main, and in the draft and this commit"), the semicolons are gone, the key IDs are in a table, the allowed dnf options in a text block, the mutants in a table. apt-partial: the cause has its own section with the three entry points as a list. xen-efi: the package versions are in two tables. 255-uki: the device and LVM ID sentences are split. The long sentences named are split.

Non-blocking

26. Frames and heavy subjects in first sentences. Fixed on 251, apt-partial, xen-efi, the latency page, 1006 ("qmemman on the main branch re-balances ..."), 1007 ("The tar writer of a backup reads ..."), pool-ephemeral-volatile. The #1010 subject, "Qubes that a management qube creates", has six words and stays.
27. Internal words. The journal excerpt with "another lane's qube starting" is the old page's own block, which the brief says to keep byte for byte. The page now says that the notes after `<-` were added by the record, and its prose says "another test". "lab" wording on 254 and 255-uki is replaced ("the test setup was removed", "settings that only the test system needed", "a key made for the test", "preparation of the test system", "the boot of the test system"). A sentence on the lab names in the logs is added on qvm-template, template-download-overrun and vmupdate-cleanup, and 545 says that the backup keeps the files of the test qube in the folder `vm37`.
28. Terms. Fixed: "qube start", "interface qube", and `AppVM` and `DispVM` in code font.
29. Phone tables and empty cells. Fixed: short link labels in Files tables, the two empty Stock cells say "baseline", and the redundant path is gone.
30. Links, line numbers, parentheticals, long sentences. Fixed: QubesOS/qubes-issues#10926 and scripts/install-build.sh are linked; the journal citation is now lines 118 to 119 and 167 to 168 (checked in the file: 118 GLOBAL_LOCK acquired, 119 do_balloon, 167 client disconnected, 168 GLOBAL_LOCK released); 255-uki has one parenthetical per sentence; the three sentences over 35 words are split.
31. Models line implied self-review. Accepted: Claude Opus 5.5 reviewed only the plan, and its round-2 slot failed. So "review by" now names the three critics that reviewed the text, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon. The eleven pages that Claude Fable 5.2 wrote say "text by Claude Fable 5.2 and Claude Opus 5.5", because Opus revised them.

## Gemini 4 Carbon

Blocking

32. 255-uki: the root of the second disk said to be mounted before the passphrase. Fixed. The arm summaries can't show the order, because their times come from the runner clock and the mount time from the kernel. The stock serial log of the dom0-built record does: same dom0 kernel, same stock module of 4.3.26, same command line, and its systemd lines show the unlock finishing before the root is checked and mounted (`Finished systemd-cryptsetup@...`, then `systemd-fsck-root`, then `Mounting sysroot.mount`). The lead now says that LVM activates the volume group before the passphrase and that the root is mounted after the passphrase unlocks the disk of dom0. The result section says the same and links that serial log, and the note on attempt 4 no longer says "before the passphrase".
33. W11 on six pages. Fixed, as point 25.
34. First sentences with a frame. Fixed, as point 26.
35. Lab names in excerpts without a note. Fixed, as point 27.

Non-blocking

36. Decisions, security framing, the trade-off between verbatim logs and style-check. Agreed. The FAILs inside verbatim blocks and in published file names are listed in SUMMARY.md as exempt.
37. Latency page phone layout; long file names in Files tables. Accepted: the legend table and both analysis blocks are now one fold whose summary says what they hold; the visible table keeps the decisive times. File labels are short.
38. xen-efi heading and missing rows. Accepted: the section is "Files", the same-page link points to it, and the patch and traces.md have rows. No other page links the old anchor (searched in the tracker and the queue).
39. Inanimate possessives. Fixed on 254 (every one listed), 255-uki ("the init of dom0", "own disk" in the table), the dracut page ("the init of dom0") and the dom0-built page ("the first commit of the pull request", "the `xen-4.19.6.gz` and `vmlinuz` of that dom0").
40. Terms. Accepted for "VM start", "GUI domain", the class names and "a real UEFI VM" (now "a QEMU/KVM guest with real UEFI firmware"). Rejected for UpdateVM: it is the name Qubes OS uses for this role. The global property is `updatevm`, and qubes-dom0-update prints "Using $UPDATEVM as UpdateVM for Dom0" (dom0-updates/qubes-dom0-update, line 148). The glossary has no other term, and the round-1 decision kept it.
41. S2, S4, S6, S11, W6, T6. Fixed: shorter subjects (see point 14); tense on 9323 ("With the patch the destination stays. In the test, the firewall qube then forwarded ...") and on the latency page ("had ... ran ... logged"); semicolons in 254 and arrows in apt-partial and xen-efi gone; one parenthetical in 255-uki; "separately" gone from 251; "This page records ..." and "This record tests the limit itself" gone. Status sentences that say which commit a record tested keep "This record tested", because a reader must know which commit the evidence belongs to.
42. #11317 closed. Fixed: "which is closed as not planned" (docs/submissions.md, refreshed 15 Dec 07:25 UTC).

## Claude Fable 5.2 slot

Answered as Claude Opus 5.5 and failed after 456 s. Not counted as a review.
