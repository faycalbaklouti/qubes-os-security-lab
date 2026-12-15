# Round 3 (prose): answers to every point

Artifacts: `docs.patch` (rewrite of `advisories/WORKAROUNDS.md`, now on base `38001e57`; the page is unchanged upstream since `32f9e19e`) and the proof record `proofs/faycalbaklouti__qubes-os-security-lab__workarounds-undo-steps/README.md`.

Writers: Claude Fable 5.2 wrote the page and the record. Claude Opus 5.5 wrote the revisions after round 2 and every change below.

Critics with a valid answer: GPT 6.3 Astra (9 blocking), Gemini 4 Neon (4 blocking), and a third critic configured as Claude Fable 5.2 that ran on Claude Opus 5.5 (2 blocking). Opus 5.5 also wrote the revisions, so that critique is not independent of the author. It is answered like the others, and the independent critiques of this round are those of GPT and Gemini.

First try of this round (14 December, 23:04 UTC): it was cut off when the lane stopped. Only GPT answered then (ship, three notes). The files are in `cut-off-attempt-20261214/`. Note 1, "A part is left out where it doesn't apply" adds little: the clause was removed, and paragraph 1 is narrowed differently in this round (Gemini 1). Notes 2 and 3, "14 prints" and "link `50-vpn-fail-closed` here": rejected, because neither text exists in the page or the record at the cited lines or anywhere else. Every mention of `50-vpn-fail-closed` in the prose is already a link.

Diff size: `1 file changed, 1666 insertions(+), 489 deletions(-)` before this round, `1690 insertions(+), 490 deletions(-)` after. The 24 added lines are what the points below asked for: Verify and Undo parts in 24.4 and 24.5, restore steps in 2, 4, 18.2 and 23.2, the check of the global form in 18.2, the note in 24.2, the `kernel-612` note, the template note for QSB-128 and the Wyng status.

Changes that no critic asked for, from the fact check of 15 December (sources in `resume-facts.md`): eight dated repository sentences now say 15 December; the status of `qubes-core-agent-windows#21` follows omeg's comment of 14 December; section 22 says that the maintainer's change is in the main, 08beta and 09alpha branches, that the issue is closed and that no tagged release has it; 0E says what the XSA tracker marks and that XSA-545 is not a crash.

Outcomes: fixed in the part or snippet that owns the text, or rejected with the reason. No point needed a new test.

## GPT 6.3 Astra

Blocking

1. Section 4 loses the original rules. Fixed. The Workaround asks to save what `qvm-firewall <named-dispvm> list` prints before Example A. The Undo says that B keeps the rules, that after A the saved rules are added back, and that `reset` gives only the default rule. The test sentence says that putting back saved rules was not tested.
2. Sections 2 and 18.2 remove a value instead of restoring it. Fixed in the text around the original blocks, which stay byte for byte. Both sections ask to note what the check printed, 18.2 also for the global default. Both Undo parts put a printed value back and unset only a value that was not set. 18.2 Verify has its own expectation for the global form: the dom0 feature prints `disabled`, and the `guid-conf` line follows by source reading, marked as not tested. Both test sentences say that putting an old value back was not tested.
3. Exceptions after the action in 10.2 and 24.4. Fixed. 10.2 gives the package-update case before the copy command. 24.4 starts with "The script has no undo, so clone the template first", and it now has a Verify part and an Undo part (base the qubes on the clone, not tested).
4. 23.2 can't recover both settings. Fixed. The check reads each template on its own and asks to write both lines down. An unset feature makes `qvm-features` exit 1 (`run.log` lines 191 and 192), which stopped the old `&&` chain. The Undo says per template: remove the feature if the line said `not set`, otherwise set the old value. The removal block has one command per template. The test sentence adds that putting a value back was not tested.
5. VPN and DNS order and the 21.1 undo. Fixed. Sections 8 and 21.2 say to start the VPN qube again for layer 2 and to keep its clients shut down. Section 8 then says "Shut down `sys-vpn` and its template, then start `sys-vpn`." Both say that the test set up layer 2 before layer 1 (`run.log` lines 304 to 357 and 1039 to 1060). The 21.1 Undo covers the disposable template of a named `sys-dns`, and its test sentence says "the template variants" were not tested.
6. Section 11 contradicts itself. Fixed. The Workaround resets each printed key unless it is trusted on purpose through a `trusted-key` line. Verify: the check prints nothing but those keys.
7. The record overstates the last policy check. Fixed. It now says that the last command found no file with `hardened` or `30-user` in its name in the policy directory, that it can't cover `50-config-input.policy` because dom0 has its own file of that name (the one 14.1 edits), and that the log doesn't show the deletion of the work directory.
8. The record gives a cause for the failed lookup. Fixed: "With both layers loaded and no tunnel, the client can't resolve `example.com`."
9. The record says 24.2 is marked as not tested. Fixed in the page: 24.2 now says to keep a copy of a policy file, to run `qubes-policy-lint` on it, to put the copy back to undo, and that the examples were not tested. The record's sentence is true now.

Non-blocking

- Paragraph 1. Fixed, as Gemini 1, and "contents" links to the contents.
- Interface-qube template in 2 and 12, and `kernel-612`. Fixed: both sections name the template. The `kernel-612` note stands after the original block of section 1 and in the Workaround of 0A.
- "Check 2 of the same block". Fixed: "In dom0, run check 2 of the block at the start of section 14."
- 18.4 Undo wording. Fixed with the suggested sentence.
- Section 19 Undo. Fixed: "On an affected directory, which has mode 777 and belongs to root, the change only adds the sticky bit." The affected state is `777 root:root`, so the `chown` changes nothing there.
- Record opening. Fixed: the result comes second, after one sentence that says what ran. The link to the page moved to the end of the paragraph, because the checker flags a link in the first sentence.
- Record baseline for 21.2. Fixed: both comparisons are with the state of boot 1, before 21.1 created the directory, and 21.2 used it again (`run.log` lines 1017, 1030 and 1217).
- Dates in section 18. Fixed: 18.1 says 15 December. The 8 December date of the move of `08-MEDIUM` and the words "which moved to the threat-model folder" are back in the section 18 introduction.
- Description of the preservation check. Fixed in SUMMARY.md, in the suggested terms: the contents of the 85 original blocks are unchanged and in their numbered sections; two blocks of 24.1 lost their list indentation; the blocks of 10 changed order; named old anchors are kept; numbered duplicate anchors are not promised.
- Navigation and the command on a phone. Fixed: paragraph 1 links the contents, and the sentence before the update command names `qubes-dom0-security-testing`. Visual statements stay limited to the screenshots given and to the measured tables.
- S6 on the `Models used:` line. Kept as one line, as the disclosure rule asks. SUMMARY.md says so.

## Gemini 4 Neon

Blocking

1. Paragraph 1 promises every part. Fixed: "Each section gives only the parts that apply to it, always in the same order: whether you are affected, the workaround, how to verify it and how to undo it."
2. The record and 24.2. Fixed, as GPT 9.
3. The record and the last policy check. Fixed, as GPT 7.
4. 25.1 and 25.3 don't say where to run the commands. Fixed. The check of 25.1 says "Run this in dom0. It changes nothing", its Workaround says "remove it in dom0", and the Workaround of 25.3 starts with "In dom0".

Non-blocking

- 18.1 date. Fixed.
- Contents on a phone. Fixed: each entry now starts with its section number as plain text, outside the link, so entries are easy to tell apart. Checked in a 390 px browser.
- Interface-qube template in 2 and 12. Fixed.
- 0A Undo and the VPN order. Fixed: shut the template down, shut down the qubes that use the net qube, then restart it. The VPN order as GPT 5.
- The record's list of untested variants and the 23.2 test note. Fixed: firewall rules in 4, 8 and 21.2, the `ipv6` feature in 8 and the values in 2, 17.2, 18.2, 23.2 and 24.5 are named. Section 4's `firewall.xml` after `reset` is listed as not checked. The 24.2, 24.4, 24.5 and 24.6 items were added to the list of steps not run. The 23.2 test note is fixed.
- "Qubes" for the operating system. Fixed in 0D, 0G, 6 (twice), 8, 11, 18.1, 18.4 (twice), 20 and 25.3. The sentence of 0E was rewritten and no longer starts with "Qubes R4.3".
- W11 in the 25.1 note under section 3. Fixed: "gets root in that target qube".
- Framed openings. Fixed for 0E, 14.2, 15.2 (which now names the CPU generation), 16.1 and 17.2. Kept for 15.1, "By default Xen does not flush ...": the main clause follows two words, and "by default" carries the point of the sentence.
- S2 in the record. Fixed for both sentences.
- S6 in 18.2 and "All of these are open". Fixed: the sentence is split at the colon, and the sentence before the table now names what is open. W10, "we" next to "this audit": rejected. The tracker is the audit's own repository, so "we" and "our" are the project's voice there, which W10 allows. They keep the audit's own actions ("our packaging PR", "we closed our duplicate") apart from the maintainers'. "This audit" appears where the page names the audit as a source that an advisory credits or not. The record stays in the third person because it describes a run.

## Claude Opus 5.5 (configured as Claude Fable 5.2)

Blocking

1. Section 4. Fixed, as GPT 1, with the suggested wording.
2. The record's clean-up paragraph. Fixed, as GPT 7, with the suggested wording.

Non-blocking

- The `#21` paragraph. Fixed with the suggested wording. It names omeg, links the comment and stands after the table. The sentence before the table says that all of them are open.
- "allows it that call". Fixed.
- 18.1 date. Fixed.
- 18.2 "newest package". Fixed with the suggested sentence.
- One dated line at the top instead of eight. Rejected. A reader comes to one section with one problem and must see there whether the fix can be installed yet. A pointer to the top would send them away in the middle of a procedure. Each sentence carries its date and was checked on 15 December, and the regular refresh of the tracker documents keeps them current. GPT asked for the opposite in sections 2 and 12, the same fact repeated or linked in the section, which the page now does.
- Template command for QSB-127 and QSB-128. Fixed in words: "The command is for dom0. A template has testing repositories of its own, and QSB-128 explains them for the template of an interface qube." No template command was tested, so the page gives none.
- Repository name before the command. Fixed.
- 0A Verify. Fixed: "Run this in each net qube you changed".
- 24.5 Verify. Added, and marked as not run.
- Record, 17.2. Fixed: the default was already `None`, so only the marker changed.
- Record, `firewall.xml` after `reset`. Fixed, under "Not covered".
- Record, "ended by hand". Fixed: "was stopped".
- Record, subject of the first sentence. Fixed.
- Record, the KSM row. Fixed: "because the test compares settings, not timing or memory".
- Inherited claims. Both fixed. 0E: the XSA tracker marks all of these as not affecting the security of Qubes OS (checked on 15 December), its DoS note covers all of them except XSA-545, and XSA-545 is a read of PCI configuration space. Section 8: "systemd ignores a lower-case `type=` and only logs a warning in the journal".
- `Models used:` lines. Fixed on the page: "review of the plan by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, review of the text by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5". The record's line already names the reviewers of its text.

## Not changed by this round

The contents of the 85 original command blocks are as before, each in its section (`check.py`: 0 missing or changed, 0 moved). The one old inline command that is gone is the old 23.2 check, replaced by the loop for GPT 4. All 76 links from other tracker pages and every in-page link resolve. `render_md.py --check`: 0 errors on both files. `style-check`: 0 FAIL on both files; the one WARN is S6 on the page's `Models used:` line.
