# RESPONSES, round 4 (author Claude Opus 5.5, 15 Dec 2026)

Round 4: clean (GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon: 0 blocking points each, verdict "ready after the non-blocking changes"). One point can't stay open: Gemini 4 Carbon gave its first valid critique of this text in this round, so the model line must name it (full model disclosure, CONTEXT-ALL.md rule 8). A changed text needs one more round before a judge can post it, as #11399's confirmation round 6 did. So the wording points that all critics agree on are applied too, and round 5 confirms the text. Every point is answered below.

## GPT 6.3 Astra

N1. "Scripts that check its exit status miss the failure", while a script can also read the error output. Applied: "Scripts that check only its exit status miss the failure."

N2. "still ends with `-> Done.`", while the update reminder follows it. Applied: "`qvm-backup-restore` shows the error but still prints `-> Done.` and exits 0."

N3. Step 2's light verb and "It". Applied: "Run the script to create a broken copy of the backup, `out/tar-error.bk`. In this copy, the qube's `firewall.xml` archive is a non-tar file encrypted with the backup passphrase:"

N4. "so the restore gets no error to report", while the command does print errors. Applied: "so the restore sees a successful worker exit."

N5. The fix link interrupts nothing if it follows the cause. Applied: "Fix: QubesOS/qubes-core-admin-client#545." now comes right after the cause paragraph, before the separate missing-chunk test.

N6. Headings, release, excerpt and fold. Kept.

N7. Title, classification and disclosure. Kept; the title warning goes to the orchestrator in SUMMARY.md.

## Gemini 4 Neon

N1. Step 2 wording. Applied, see GPT N3.

N2. "also only logs an exception" is broader than the code, which catches `QubesException`. Applied: "In 4.3.36 a normal restore also logs a `QubesException` from `_restore_vm_data()` and continues." (EVIDENCE-round-2.txt: `except QubesException as err:` in `restore_do()` at v4.3.36.)

N3. The fold lead-in repeats "run" and mixes tenses. Applied: "This excerpt leaves out steps 4 and 5, the two `--verify-only` runs." and "so the control restore used the same name."

N4. TRACKER_SHA. Agreed; the judge replaces it when the folder is published and checks that the link resolves.

## Gemini 4 Carbon

N1. Step 2 wording. Applied, see GPT N3.

N2. `QubesException` and the double adverb. Applied, see Neon N2.

N3. TRACKER_SHA. Agreed, see Neon N4.

N4. The model line lacks Gemini 4 Carbon. Applied: "review by Gemini 4 Neon, GPT 6.3 Astra and Gemini 4 Carbon". The title warning goes to the orchestrator.

N5. Decisions that match maintainer norms. Kept.

## Choice

All three critics chose A. A stays.
