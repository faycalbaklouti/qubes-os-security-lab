# RESPONSES, round 2 (author Claude Opus 5.5, 15 Dec 2026)

Round 2: blocking (GPT 6.3 Astra 4 blocking, 11 non-blocking; Gemini 4 Neon 1 blocking, 6 non-blocking; Gemini 4 Carbon 2 blocking, 3 non-blocking). Every point is answered below. The fold is unchanged byte for byte (it equals lines 1-68 of restore-steps.perf2bm.log, the launcher's last line left out). The visible prose, the excerpt under Actual behavior, the model line and the proof folder changed.

## GPT 6.3 Astra

B1. "before it reports a wrong passphrase" names a cause the output doesn't show. Fixed: "before it reports that the header failed verification", which is what the printed error says ("Corrupted backup header (hmac verification failed)").

B2. The 256 MiB memory claim has no measurement behind it. Fixed: the clause is gone. The body names no memory figure.

B3. "the time grows linearly with p" is a rule from three points. Fixed: "The time was roughly proportional to `p` in these three runs. If that holds for larger values, `p` at 2^18 would keep the check busy for about an hour and a half." The estimate now states its assumption (335 s x 16 = 5360 s, about 89 minutes).

B4. The raw run has no public permalink. Fixed: proof-for-publish/QubesOS__qubes-issues__11401/ now holds the script and the raw log exactly as they ran (restore-steps.sh, restore-steps.raw.log = restore-steps.perf2bm.log byte for byte) and a new README (style-check --kind issue: 0 failures, 0 warnings). The earlier contents of that folder (time-p.sh and time-p.log from the non-Qubes build host) are no longer cited and moved to ISSUE-qubes-issues-11401/old-proof-folder-20261214/. Additional information links the folder with the token TRACKER_SHA, which the judge replaces with the tracker commit that publishes it (CONTEXT-ALL.md rule 6, as for #11399).

N1. Split the opening sentence. Fixed: "Verifying a crafted backup keeps one dom0 CPU core busy at \"Checking backup content...\" for minutes or longer before the restore tool rejects its header." Then one sentence on what sets the time, one on who can set it.

N2. "Nothing is decrypted or restored". Fixed in your direction: "The tool restores nothing from such a header, so this is a denial of service only." The kind stays `bug`.

N3. Precondition. Fixed: "Anyone who can change the backup file can set that cost, including a qube that stores the backup."

N4. Step 3 wording and the reason for the refusal. Fixed: "try to decrypt the same file with the default limits of scrypt", and Actual says scrypt refuses the file at once "because of the CPU time it would need", which is its printed message.

N5. "within a few seconds" sets a deadline no source gives. Fixed: "The verification rejects such a header right away, as scrypt itself does in step 3." The reference is the observed step 3, not a deadline.

N6. Name the tool and give the reason for `-f`. Fixed: "`qvm-backup-restore` checks the header with `scrypt dec -f`, as line 316 of restore.py in 4.3.36 shows." Then the reason, from the commit that added the flag (89ee4931, "Fixes QubesOS/qubes-issues#4683": "Do not fail the restore operation if scrypt anticipate it will take considerably more time or memory, than while creating the backup"): "It lets a restore go on when scrypt expects it to need much more time or memory than the backup did, for example on different hardware or under load (#4683)."

N7. The full-restore inference. Fixed by dropping it and its second permalink. The one limitation sentence says what was tested: "I tested only `--verify-only`, on a local file in dom0, not a full restore or a backup read from a qube."

N8. Structure. Kept: release and package, six headings, numbered steps, the same-file comparison, the timing context, one excerpt and one fold.

N9. "Fix: ... It also covers ...". Rejected: "Proposed fix" adds nothing for a maintainer who sees an open PR, and "It also covers" is what PR #545 states (it names #11383 and #11402 as fixed by it). #11399 uses the same form.

N10. Disclosure. Kept: `unknown` for the finding, as attribution.json records it.

N11. The title's "for hours". Not changed here: titles are outside this body-only edit (CONTEXT-ALL.md). It goes to the orchestrator in SUMMARY.md, with the measured 335 s and the marked estimate.

CHOICE: B as revised. Kept.

## Gemini 4 Neon

B1. The 256 MiB figure is wrong (B plus V is 272 MiB) and unmeasured; "it" is unclear. Fixed: no memory figure is left (GPT B2), and the sentence names "the check".

N1. Opening sentence: length, "the tool" before the tool is named, and the cause. Fixed as in GPT N1: "the restore tool" in sentence 1, "The tool" after it, and the time is tied to the scrypt cost in the header, not to a separate passphrase check.

N2. "scrypt's own limits" (W12) and step 2's bare command (S7). Fixed: "with the default limits of scrypt"; step 2 is "Verify the backup and time the check: ...".

N3. Actual paraphrases the error, and the excerpt shows the script's banner and `[exit 1]` lines after a verbless lead-in. Fixed: the wording follows the printed error (GPT B1), the lead-in is a sentence ("This is my run in dom0 on a bare-metal R4.3.2 machine (Intel Xeon E-2386G, KSM off):"), and the excerpt shows only the two commands and their own output. The fold keeps the script's lines.

N4. Second permalink, "the tool" and "the restore", unquoted `p`. Fixed: one permalink (line 316), the tool is named first and then called "the tool", `p` is in backticks.

N5. The limitation leaves out that the file was local. Fixed as in GPT N7.

N6. Verification attribution. Rejected: RESUBMIT-ATTRIB/attribution.json records "verification: Claude Opus 5.5" for #11401 (session SPLIT2), not `unknown`. The run this body cites was written by Claude Fable 5.2 and started by Claude Opus 5.5 (lane notes, 14 Dec 22:05 and 22:15 UTC), so "verification by Claude Opus 5.5 and Claude Fable 5.2" stands. The review list now names every critic with a valid critique in rounds 1 and 2: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

CHOICE: B. Kept.

## Gemini 4 Carbon

B1. Memory claim unmeasured and inaccurate. Fixed as in GPT B2 and Neon B1.

B2. The second permalink doesn't show the claimed order. Fixed as in GPT N7: the inference and the link are gone.

N1. Decisions that match the norms. Kept.

N2. Opening sentence (S6, W1, T7). Fixed as in GPT N1 and Neon N1. Where verification runs is said in step 1 ("in dom0"); paranoid mode isn't part of these steps.

N3. "Nothing is decrypted or restored" (S3 prompt). Fixed as in GPT N2, in the active voice.

CHOICE: B. Kept.
