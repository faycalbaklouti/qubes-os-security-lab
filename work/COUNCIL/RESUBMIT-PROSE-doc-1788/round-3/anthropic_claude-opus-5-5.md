BLOCKING: none

NON-BLOCKING:
- Paragraph 2: "`qvm-backup-restore` already verifies each part before extracting it." The sentence after the scope sentence has no connective, so the reader has to guess how it relates (T2/T3, W6). It decides whether normal restores are affected, so say that. | "`qvm-backup-restore` isn't affected, because it verifies each part before extracting it."
- Sentence 2: "in the last part of a backed-up image" is vague, because the backup holds two kinds of image (W1/W9). The trace names `private.img` and the page uses that file name. | "With one bit flipped in the last part of `private.img`, the step 8 pipeline prints errors, but it writes the complete image and exits with status 0:"
- Paragraph 3 starts with a lowercase program name: "scrypt checks a part only after writing out all of its data, ...". It reads like a broken sentence on the rendered page (W1; sentence form). | "The scrypt tool checks a part only after writing out all of its data, and steps 6 and 8 pipe that output into gzip and tar."
- Paragraph 3: "Both steps now decrypt each part to a temporary file ...". Step 6 has only one part, so "each part" overstates what step 6 does (T7). | "Both steps now decrypt to a temporary file and pass it on only if scrypt succeeds."
- The "Normal use" fold shows a host identifier and harness paths: `restore host: boot_id=e8ad5338-...` and `/data/cmds/page/gz/step8.sh`. D2.5 keeps lab identifiers out of folds too. The lines are in the published log, so the raw-log link still covers them. | Drop the `boot_id` line from the folded excerpt. Optionally note once in the first fold that `/data/cmds/<variant>/` is where the harness writes the page's commands.
- Paragraph 4: "That status comes from tar, and I tested only GNU tar." The sentence carries two propositions (S6). | "That status comes from tar. I tested only GNU tar."
- The visible text is about 336 words, against a reference of 60 typical and 100 long for this repository (`qubes-doc.md` section 6; D2.10 asks for one to three sentences). Earlier rounds kept the security grounds and the verification sentence as D4.1 and the user's rules require, so this is information only. | No change. Don't add anything in later edits.

CHOICE: n/a. The artifact offers no options. The question of a table against prose was settled in round 1, and this round answers the one point left from round 2: wherever the text gives an exit status, it now belongs to the pipeline.

VERDICT: ready after the non-blocking changes
