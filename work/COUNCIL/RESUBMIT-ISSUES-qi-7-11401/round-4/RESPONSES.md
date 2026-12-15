# RESPONSES, round 4 (author Claude Opus 5.5, 15 Dec 2026)

Round 4 (run again at 16:43 UTC, done 17:27): blocking, 3 valid critiques (GPT 6.3 Astra 1 blocking, 11 non-blocking; Gemini 4 Neon 0 blocking, 9 non-blocking; Gemini 4 Carbon 0 blocking, 13 non-blocking). Every point is answered below. The fold is unchanged. EVIDENCE-round-5.txt adds the header-check call chain at v4.3.36 and the timing sums of the run.

## GPT 6.3 Astra

B1. The README's warning understates the cleanup risk: the cleanup runs from `/` over an unquoted command substitution, so word splitting and pathname expansion can turn one matching name into other deletion targets. Fixed as asked, with the script and the log unchanged: "Don't run this script. Its cleanup can delete unrelated files. Use the steps in the issue instead." (restore-steps.sh lines 12-13: `cd /`, then `for d in $(ls -d /var/tmp/restore* ...)`.)

N1. Summary sentence 2: heavy subject, and the cost presented as the only cause of the time. Fixed: "Anyone who can modify the backup can choose the scrypt cost of that check, including a qube that stores the backup." The measured relation stays in Additional information.

N2. "The verification fails in the end" repeats sentence 1. Fixed: "The only effect I observed was a denial of service." The kind stays `bug`.

N3. "at once", "right away" and "stops at once" suggest a timed comparison that the script didn't make. Fixed in Actual ("In step 3 scrypt refused the file because it would take too much CPU time.") and in the README ("Without `-f`, `scrypt dec` refused the 2^14 `backup-header.hmac` with ..."). Expected keeps "right away", as suggested: the three timed checks add up to 440.9 s of the 441 s between the run's stamps, so everything else, scrypt without `-f` included, took at most about two seconds (EVIDENCE-round-5.txt section 3).

N4. The reason for `-f`, closer to the introducing commit. Fixed, from 89ee4931 ("decryption may be slower than initial encryption (different hardware, different system load etc)"): "It lets a restore go through on slower hardware or under more load than when the backup was made (#4683), so the fix can't just drop it."

N5. The 2^18 estimate. Kept, with the sentence asked for: "I didn't test that value." It is the one place where a reader sees how the title's "for hours" can come about; the brief changes titles only for a new kind tag.

N6. "Proposed fix:" in the body and the README. Rejected, as in the first attempt of this round (N8): "Fix:" is the form the other bodies of this lane use for an open PR (#11399 and #11400 are queued with it), and GitHub shows the PR's state beside the cross-reference. Round 5 asks the arbiter which form maintainers would take.

N7. README: delete "This run shows it ...". Fixed (deleted).

N8. README: "Dom0 reported 3875 MiB of RAM. KSM was off." Fixed: "The machine ran Qubes OS 4.3.2 on bare metal with an Intel Xeon E-2386G, and dom0 had 3875 MiB of RAM. KSM was off." The rationale clause is gone, and dom0 is in lower case (Neon N8).

N9. Template, release, steps and scope. Kept.

N10. Evidence placement. Kept; the judge replaces TRACKER_SHA.

N11. Disclosure and editing. Kept. The S6 warning on the model line and the title warning are answered in the lane note (the title is fixed by the brief).

## Gemini 4 Neon

N1. Summary sentence 2 (S2, S6, repeated "can" and "set"). Fixed, see GPT N1.

N2. Actual sentence 2 in the present tense. Fixed: past tense, no comma ("refused the file because it would take too much CPU time").

N3. Line 316 shows the launcher adding `-f`, not the header check. Fixed: "In 4.3.36 the restore tool starts scrypt with `-f` ([restore.py line 316](...)), also for the header check." The link now carries only what the line shows; the header check reaches that launcher through `_verify_and_decrypt` (lines 1152-1155 and 1222, EVIDENCE-round-5.txt sections 1 and 2).

N4. "option" twice as subject, "run" with two meanings, "a header" in step 1. Fixed: the second option sentence starts with "It"; the timing paragraph says "in these three checks"; step 1 says "a plain header and a `backup-header.hmac`".

N5. Verification attribution. Rejected: the entry for #11401 in RESUBMIT-ATTRIB/attribution.json records "verification: Claude Opus 5.5" (SPLIT2, basis "tool outputs matched against the linked trace or proof files"); only finding and review are `unknown` there. With the run this body cites (written by Claude Fable 5.2, started by Claude Opus 5.5), "verification by Claude Opus 5.5 and Claude Fable 5.2" follows rule 8 of CONTEXT-ALL.md.

N6. README: "the same file" and "It is kept". Fixed: the README names `backup-header.hmac` where scrypt runs without `-f`, and says "The script `restore-steps.sh` is kept as the record of what ran".

N7. README: "the launcher", the root and lock assumptions, one dense paragraph. Fixed: "The last line of that log, `script rc=0`, was added by the command that started the script." The warning now tells readers not to run the script at all and to use the issue's steps, which also covers root and the lock file. The section is two paragraphs of complete sentences, without label fragments.

N8. README: tense, CPU time, "since the result is a time", "Dom0". Fixed: "refused" in the past tense; "Each time is wall-clock time, and 97 to 99 % of it was user CPU time." (EVIDENCE-round-5.txt section 3); the rationale clause is gone; dom0 in lower case.

N9. README model line without the review step. Fixed: "review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon", the critics with valid critiques of the README in rounds 2 to 4.

## Gemini 4 Carbon

N1 to N4 (opening and kind, template and release, steps and comparison, excerpt and fold). Kept. The optional note in step 1 about a smaller exponent isn't added: Additional information gives the 21 seconds at 2^10, which tells a reader the same.

N5. Additional information scope; optionally trim the three timings. Rejected: the three numbers are the evidence for "roughly proportional" and for the estimate, and in the fold they sit inside a 70-line log that a reader would have to search. The conditional estimate and the untested-scope sentence stay, as suggested.

N6. Omissions and proof folder record. Kept.

N7. Summary sentence 2 (S2, S6, W9). Fixed, see GPT N1; sentence 2 no longer says "its header".

N8. Actual tense. Fixed, see Neon N2.

N9. Repeated "The option". Fixed ("It lets ...").

N10. "run" and "runs". Fixed ("in these three checks").

N11. README lines 5 and 9 (W7, W9, S3). Fixed: "The scrypt header of `backup-header.hmac` can ask for a large cost, and the verification then keeps a dom0 core busy until scrypt finishes. Only then does the tool reject the backup." and "The script `restore-steps.sh` is kept as the record of what ran".

N12. README model line. Fixed, see Neon N9.

N13. Style-check warnings (title prefix, model line length). Left as they are, with the reasons in the lane note; the title note goes to the orchestrator in SUMMARY.md.

## Choice

All three critics chose B. B stays.
