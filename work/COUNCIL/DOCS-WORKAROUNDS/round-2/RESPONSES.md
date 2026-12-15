# Round 2 (prose): answers to every point

Artifacts: `docs.patch` (rewrite of `advisories/WORKAROUNDS.md`, base `32f9e19e`) and the proof record `proofs/faycalbaklouti__qubes-os-security-lab__workarounds-undo-steps/README.md`.
Writers: the page and the record were written by Claude Fable 5.2. Both Fable 5.2 routes then failed, and the session moved to Claude Opus 5.5, which wrote every revision below. Opus 5.5 was a critic in this round, of Fable's text. Round 3 is run with Opus 5.5 as the author, so it doesn't judge its own revisions.
Critics with a valid answer: GPT 6.3 Astra (11 blocking), Gemini 4 Neon (6 blocking), Claude Opus 5.5 (3 blocking). Gemini 4 Carbon did not run in this round.
Diff size: `1 file changed, 1631 insertions(+), 489 deletions(-)` before this round, `1666 insertions(+), 489 deletions(-)` after. The 35 added lines are the Undo and Verify parts, record-keeping steps and caveats that the points below asked for.

Outcomes: fixed (in the part or snippet that owns the text), rejected (with the evidence), or out of scope (recorded in SUMMARY.md as a follow-up). No point needed a new test branch.

## GPT 6.3 Astra

Blocking

1. Record: "eleven", "Every undo brought the original state back". Fixed. The lead says twelve sections and states the result as "every setting that could be checked went back", names the failed first `netvm` undo of section 4 and the empty directories after 9, 21.1 and 21.2. The comparison paragraph now counts four `NO` lines from three causes, and calls the first one a wrong undo step that the page now fixes. The missing GUI check is in "Not covered".
2. 0A "No live test of these settings was completed" contradicts the record. Fixed. 0A now says the two settings took effect on a live test net qube (linked) and that no test showed they prevent a crash. The same in 0A Verify and in the XSA-547 note of 0E.
3. Evidence key lumps models with code runs; 0A gives all three bugs the same weight. Fixed. The key has a separate row "model, source reading". 0A opens: "A test qube crashed the kernel of its net qube through one of three reported bugs ... The other two rest on source reading and models."
4. Section 2 block applies and reverts in one block. Fixed without editing the block, which is an original command block kept byte for byte: the sentence before it says to run the first command now and that the last one is the undo for later. Verify in 2 and 18.2 now says that only the `guid-conf` line shows the setting is in use, not the feature value. The Undo part of 2 says that only the feature value was checked in the run, and why.
5. Section 4 alternatives in one block; 8 and 21.2 replace rules without saving them; "All of these steps were run". Fixed. Section 4 says Examples A and B are alternatives and the last command is optional. Section 8 Layer 1 also asks to note the `ipv6` value; 21.2 Layer 1 asks to save the rule list first. The undo of 8 and 21.2 distinguishes putting back saved rules from `reset`, and the test sentences say the test qube had the default rule and no `ipv6` feature, and that putting back own rules was not tested.
6. Section 9: the warning about qubes behind the firewall came after the test. Fixed. Step 1 now says, before the test, that the rules of every qube behind the firewall qube stop applying and that the qubes which must stay blocked are shut down first. Step 3 repeats it.
7. 21.1 and 21.2 undo only the `/rw` variant; 21.1 doesn't save `rc.local` or restart the resolver. Fixed. 21.1 asks to keep a copy of `rc.local`, Verify says to start `dnscrypt-proxy` again, and both Undo parts cover the template variant (marked untested) and the shutdown order.
8. `-D` resets in 17.2, 23.2 and 24.5 shown as restoring old values. Fixed. 17.2 and 24.5 ask to write down the property lines first; Undo uses `-D` only for a line marked `D` and sets the written value otherwise. The test sentences say the value was at its default (17.2, 24.5) or unset (23.2), and 24.5 says only the `audiovm` reset ran. The record says the same under "Not covered".
9. 24.4: `passwd -S root user` and `findmnt -no OPTIONS /rw /home` can't give the promised results. Fixed, and it corrects inherited commands. Checked on this host: `passwd -S root user` prints usage and exits 2 (Ubuntu `passwd` 1:4.13, the same shadow package family Devuan uses), and `findmnt` with two paths reads them as device and mount point (exit 1). The Devuan record checked each account separately. The page now gives `passwd -S root`, `passwd -S user`, `findmnt -no OPTIONS /rw` and `findmnt -no OPTIONS /home`. SUMMARY.md lists this as a corrected command.
10. Section 25 blanket test claim; 25.4 Verify and Undo. Fixed. The intro now says each subsection states what its record covers. 25.4 Verify separates a lint of the user's own policy (the example line passed `qubes-policy-lint`, linked) from the kit that tests the fix, and Undo covers both systems.
11. Old numbered anchors (`#am-i-affected-2` and so on) now point elsewhere; old title anchor missing. Old title anchor: fixed, `immediate-self-checks-and-tested-workarounds-for-qubes-os-432` is now an id in the H1. Numbered duplicates: rejected. GitHub numbers repeated headings in page order, so the new page can't keep their old targets without renaming the "Am I affected?" headings. No link uses one: `check.py` lists all 76 links from the other tracker pages, and none is a numbered duplicate; the hourly snapshot of our open issues and PRs contains no link into this page at all. All named old anchors resolve (0 unresolved).

Non-blocking

- Blanket promise in paragraph 1. Fixed: "Where a workaround exists, the section then gives it ... A part is left out where it doesn't apply."
- "one clipboard case" against "8 of the 13". Fixed. The clipboard advisory's table shows that of the five failing cases one is a clipboard case (a reply one hour late) and four are a property allocation case and three window-management cases. Section 12 says so and links the table next to the count. The update table stays "one clipboard case", which is correct.
- Section 3: `backup-restore-in-progress` is not cleaned up. Fixed. After the clean-up block: the restore tool removes that tag at the end of a restore (`qubesadmin/backup/dispvm.py`, release4.3 `57a4b6c`, lines 246 to 260), so a qube that keeps it belongs to a restore that is running or didn't finish, and it should be checked first.
- Section 7 label; 10.2 restart; 17.2 property check; 24.1 "the last command above". Fixed, all four.
- 19 and 25.2a "nothing to undo" for persistent actions. Fixed: "Keep the corrected permissions" and "Leave the entry out", each with the reason.
- Record wording: "resolves nothing", exceptions, passive opening. Fixed for the first two (the lookup of `example.com` failed, and why; four `NO` lines from three causes). Passive opening rejected: the subject of those sentences is the run's steps, which S3 allows, and the other proof records of the tracker use the same form.
- W11 at 539 and 1535. Fixed: the policy features and properties and the three profiles are named in words; the exact names stay in the block above and in the check command.
- Previews and audit counts ("three parts", "Step 1 is the test", "124 repositories"). Fixed for 0E (deleted). Rejected for section 8: it is the only section with Step headings instead of the four standard parts, so the sentence maps them. Rejected for section 17: "124 repositories" is a fact of the old page that says how wide the audit behind these items was.
- Navigation and evidence placement. Kept, as the critic advised. The phone images in the context were only the top of the page; the whole page was measured in a 390 px browser instead (10 tables, 0 scroll sideways) and its tiles were looked at.

## Gemini 4 Neon

Blocking

1. 24.5 claims an untested `netvm` reset and advises `-D`. Fixed, as Astra 8.
2. Record count, time range, "not failures", 20 seconds. Fixed: twelve sections, policy check at 22:11 UTC, four `NO` lines from three causes, and the lookup's start and the next command (21:40:48 to 21:41:27) instead of a number the log doesn't show.
3. Clipboard numbers and link. Fixed, as Astra's second non-blocking point. The four non-clipboard failures are named; the "Still open" cell is correct as it is.
4. 0G names `sys-usb` instead of `sys-usb-dm`. Rejected. Trace 23 says the trigger ran "as root inside real sys-usb-dm targeting sys-usb", and then "sys-usb reads sys-net marker 0x13572468deadbeef via stale 0xfeff0000" and "sys-usb writes 0xfeedfacecafebeef, confirmed from dom0 on sys-net". So `sys-usb` did the reading and writing. The sentence was unclear about the order, and now reads: "The lab gave itself root in `sys-usb-dm` and triggered the bug there. Afterwards `sys-usb` could read and write a marker in the memory of `sys-net` through the freed page."
5. Incomplete or misordered Undo parts (10.2, 8, 18.2, 18.3, 25.2b, 24.6, 18.4). Fixed, all seven. 10.2 shuts the template down and restarts its qubes, notes the leftover copy and the case of an updated package. 8 puts Layer 1 before the restart and narrows the test claim. 18.2 and 18.3 restart the qube, 18.3 says dom0. 25.2b and 18.4 have an Undo part, 24.6 an undo sentence marked untested.
6. Jumping into a subsection loses the command, the place to run it or the caveat. Fixed. 14.1 and 14.2 point to the block in section 14 and say dom0. 15.1 and 15.2 repeat that they were not tested on real hardware. 25.1 to 25.3 and the first record of 25.4 name their test environment (the second 25.4 record doesn't state one), and 25.2a, 25.2b and 25.4 say "Run this in dom0. It changes nothing." Paragraph 2 now says that the checks under Am I affected? change nothing unless they say so, which holds for every such check on the page.

Non-blocking

- Glossary and spelling: fixed for "Qubes" at the start of a sentence (0A, 18.1, 18.5), "Qubes" for the system (0A fold, 18.1, 19), "labelled" (18.2, 20) and the backticks at 19, 21.1, 22 and 24.4. Rejected for the list of qube names in 24.5: five names in code font in one sentence break W11, and the same names are in code font in the rest of the page.
- D0 faults. Fixed for the visible W11 lines that could be named in words, the semicolons in the 18.2 fold, the 37-word sentence in 11, the capitalized ratings ("high", "critical rating"), the possessive in the 1 fold and these openings: 7, 9, 11 (Split-GPG), 17.3, 17.4, 18.4, 18.5, 19, 21, 23.3, 24.6, 25.1, 25.2a, 25.3. Rejected for three lines. The `qubes-nmhook` warning (18.4) keeps the three event names, because they are exactly what a reader must not add. The opening of section 6 keeps its frame, because moving it would give an eleven-word subject (S2). Identifiers inside folds stay, because W11 itself sends file and line detail to the folds.
- Section 2 Undo understates the limit. Fixed, as Astra 4.
- 25.2a lost the link to `#11413`. Fixed.
- 24.5 command, 17.2 Verify, 17.4 Verify, shutdown order in 21.1 and 21.2, 21.2 layer 1 undo. Fixed, all of them. 17.4 now has a Verify part with `qubes-policy-lint`; its four lines passed that check (record, `policy-lint.log`).
- Section 3 PR table and the QSB-128 row. Fixed: two columns, and the QSB-128 row names the template of an interface qube, as QSB-128 does ("in dom0, and any template used for Interface Qube").
- Record omissions. Fixed: 21.2 in item 4, the untested items of 11 and 24.2 and the leftover copy of 10.2, and the `Models used:` line names the reviewers.

## Claude Opus 5.5

Blocking

1. Record lead claims more than the log. Fixed, as Astra 1.
2. `-D` in 24.5 and 17.2. Fixed, as Astra 8.
3. Shutdown order only in two places. Fixed. The page now tells readers to shut down the qubes that use a net qube before restarting it in 0A (Verify and Undo), 8 (Undo), 9 (Step 2, Step 3 and Undo), 21.1 (Workaround and Undo) and 21.2 (Workaround and Undo). The record's item 2 lists those sections.

Non-blocking

- 18.2 undo partly run. Fixed in the page and the record.
- "eleven", probe locations, item 4, 20 seconds, time range. Fixed.
- KSM on the host not in a log. Fixed: the record says it was read from the host's settings and is not in these logs.
- Lint files. Fixed: the record says where they were, that the directory was deleted, and points to the last line of `policy-lint.log`.
- Reason for the missing GUI file. Partly fixed: the record says why the file was missing was not checked, and points to Trace 42, which shows the file. Guessing a reason would go beyond the log.
- `netvm` cause, 21.2 cause, paragraph 1, 0A default marker, 10.2 updated package, 21.2 wording, section 2 order, `Models used:` lines. Fixed, all of them.

## Not changed by this round

The 85 original command blocks are byte for byte as before, each in its section (`check.py`: 0 missing or changed, 0 moved). The one inherited text change outside the blocks is the corrected Devuan check of 24.4 (Astra 9).
