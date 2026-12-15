# RESUBMIT-ISSUES-qi-8-11412, round 4, prose

Decisions by GPT 6.3 Astra. The input is the fourth-round body, SHA-256 3b61233d79dc858ed1bdc455a89575b75db994837ffd60f9a888c8f1897a2ba9. The full input and the style check match the issue folder. No new system test.

## Claude Opus 5.5

No blocking points.

1. Retain the lead. "For a target outside the backup" and "for that target" identify the boundary. The next paragraph names the target of the write. Repeating "that qube" for both qubes, as in the suggested sentence, makes it harder to tell them apart.
2. Retain "I tested it". Testing paranoid mode is precisely the observation. The next sentence identifies what the restored qube did. The release and package immediately precede the summary.
3. Retain the manual link. Lines 34-39 contain both complete sentences about malicious creation and the recommended mode. Lines 32-33 concern passphrase integrity before restore, not the distinction in this report.
4. Retain the distinction between an event in the past and the log the reader can inspect now. "Now contained" refers to the second check in the same run, after the first check found no file.
5. Retain step 3. Locating the recorded call identifies the dividing line for a single comparison. No reader action on a system or extra shell command is hidden in it.
6. Retain the check. The command shows the exact prefix. The following sentence asks about the names, not the class or trustworthiness of every result. No assumption that all results are genuine management qubes is needed.
7. Keep the log inspection. It covers the before and after observations and does not require a new restore. PR 50 carries the proposed fix.
8. Keep both short paragraphs. The qualification about the command line and the observed write are both required.
9. Agreed on the trace, restore dialog, expected behavior, reviewer and writer sources, absence of a new-issue mention, and fixed title and model line. No change to those items.

## Gemini 4 Neon

No blocking points.

1. Retain the conditional. The target is expressly outside the backup. The following paragraph identifies the write destination, and Actual shows that dom0 started the restored qube. The condition has to precede the privilege statement to avoid implying that restoring alone grants access. S2 is informational.
2. Retain the pronoun for the reason in Opus point 2. The experiment covered a paranoid-mode restore followed by the logged call; it was not a test of the GUI.
3. Keep the link label. Both source files are introduced as logs. "Unpatched run" distinguishes the installed package from the other runs in the proof. The file is named immediately afterward.
4. Keep the command as shown. The introduction expressly applies the shortening throughout and says that both logs have the original names. The folded line matches the visible line. Comparing the second file check to two independent dom0 entries is intentional: the file alone would not establish which qube obtained access.
5. Keep the source distinction as in Opus point 4. The qrexec line is a policy decision from dom0, and the fold shows the journal query. It makes no claim that a separate file holds that policy log.
6. Keep the environment anchor. The previous links already lead directly to the two results. The extra link is for the setup, versions and test scope; it opens the same proof README, which includes the result table. The short issue does not need another copy of the table.
7. "Your restore records" means the user's own record of what they restored, not a Qubes tool. Retain the comparison rather than advising removal based on the prefix. A qube can also remain after a failed run. The log's tagging warning rules out treating a missing tag as proof of origin.

Choice: keep verification against existing records, the CLI-only qualification, sourced Expected, the separate file and dom0 evidence, the open PR link, one folded excerpt and the single disclosure. The title prefix and long model warning are addressed in NOTES.md. The stative "was halted" corresponds to Halted in the trace.

## Gemini 4 Carbon

No blocking points.

1. Keep "for that target" attached to the run. It limits which later operation triggers the problem. Moving it solely to "root access" could imply the very next run for any target matters. The target is outside the backup and the next paragraph identifies where the file appeared.
2. Keep the reference to testing paranoid mode, as in Opus point 2. The backup type and command-line qualification matter here. The next sentence gives the target of the write.
3. Keep the comparison to the dom0 logs. Step 2 already says the file was absent. Matching the source named in the file and the independent dom0 records is what distinguishes this from an unverified statement in the file.
4. Keep the past events and present evidence distinct, as in Opus point 4.
5. Retain the anchor for the environment. The results in steps 1 and 2 are direct links to the logs, while the third link takes the reader to the exact test conditions in the same document. See Neon point 6.
6. Agreed on the template, release, target and fix references, mode and design sources, separate excerpts, passive inspection, fold, lack of a new-issue mention, title and full model credits. NOTES.md answers both warnings.

## Result

The completed round is clean: three valid reviews, zero blockers. Fable returned no usable verdict this round and is not counted here. Its valid round 3 review remains credited. The per-critic transcripts agree with the actual-model fields. All optional points are resolved above. The body is unchanged after the review. Against the current body the shortstat is +68 -15, including the new disclosure, separate source excerpts and evidence fold. No arbiter is needed.
