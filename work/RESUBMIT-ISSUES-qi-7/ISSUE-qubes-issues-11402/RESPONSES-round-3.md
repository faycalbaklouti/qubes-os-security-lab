# RESPONSES, round 3 (author Claude Opus 5.5, 15 Dec 2026)

Round 3: blocking, 2 valid critiques (GPT 6.3 Astra 2 blocking, 9 non-blocking; Gemini 4 Neon 0 blocking, 6 non-blocking; Gemini 4 Carbon timed out after 900 s, no critique). Every point of the two valid critiques is answered below. The fold is unchanged apart from its lead-in.

## GPT 6.3 Astra

B1. "4.3.36 lacks that change, so it logs any extraction error and still ends with `-> Done.`" claims more than the code shows, and this run printed no outer "Error extracting data" line. Accepted. The paragraph now gives the two layers in the order the run shows them. First the worker: "In both 4.3.36 and `main`, `cleanup_tar2()` logs the tar error and goes on. A unit test shows that the extraction worker then exits with code 0 ([test log]), so the restore gets no error to report." Then the 4.3.36 catch, in the words suggested: "In 4.3.36 a normal restore also only logs an exception from `_restore_vm_data()` and continues. Since QubesOS/qubes-core-admin-client#520, `main` reports that exception as a failure." (EVIDENCE-round-2.txt: `restore_do()` at v4.3.36 logs 'Error extracting data' and goes on to "-> Done."; on `main` it keeps `extract_error` and raises.)

B2. "took the same path without it" can be read as a restore without the passphrase, and the record shows the same extraction error for the private volume, not the same tar failure. Fixed as suggested: "I used the backup passphrase to make the broken archive, but removing a chunk from the outer archive needs no passphrase. In a separate test, an uncompressed backup lacked the second chunk of a qube's private volume. The restore logged `unable to extract files`, exited 0 and left the volume empty ([test record])." (README-545-truncated-chunks.md: qube private volume, second chunk missing, 4.3.36 "exit 0, `-> Done.`", "`ERROR: unable to extract files for .../vm24/private.img.000` is logged even by 4.3.36", "the restored qube's private volume is empty".)

N1. "that archive" has no antecedent in the summary. Fixed: "When tar can't extract one of the qube's archives, `qvm-backup-restore` prints the error but still ends with `-> Done.` and exits 0. Scripts that check its exit status miss the failure."

N2. The steps assume `test-qube-1` is the restored name. Fixed: "The names `test-qube` and `test-qube-1` must be unused."

N3. Step 2 in three sentences. Fixed: "Make a broken copy of the backup with the script. It writes `out/tar-error.bk`, in which the qube's `firewall.xml` archive is a non-tar file encrypted with the backup passphrase:"

N4. The colon fragment around `cleanup_tar2()`, and "reports an error". Fixed, see B1: "In both 4.3.36 and `main`, `cleanup_tar2()` logs the tar error and goes on." The `main` sentence now names what it reports (the exception), not a worker error.

N5. The update reminder in the visible excerpt. Fixed: the line is cut there and marked with `...`, as the lead-in says; the fold keeps it.

N6. Replace TRACKER_SHA with the publishing commit. Rejected: CONTEXT-ALL.md reserves that token for the judge, who publishes the folder and puts in the commit that holds it; this lane has no credentials and can't know that commit.

N7. Keep the failed restore and the control together in the fold. Kept, with the lead-in naming the cut steps and why.

N8. Headings, release, classification, in-place edit; the title warning. Kept. The title is fixed by the brief; the warning goes to the orchestrator in SUMMARY.md.

N9. Model line. Kept: "review by Gemini 4 Neon and GPT 6.3 Astra" are the critics with valid critiques in rounds 1 to 3; Gemini 4 Carbon has none so far and isn't named.

## Gemini 4 Neon

N1. "took the same path without it" (W7, T7). Fixed, see GPT B2; the passphrase point is made once, in the first sentence of the paragraph.

N2. The ten-word subject and the error put on the qube (S2, S3). Fixed, see GPT B2: the subject is now "an uncompressed backup", then "The restore logged ...".

N3. "that archive" (W7, T2). Fixed, see GPT N1.

N4. "the fix" before the fix is named. Fixed: "A unit test shows that the extraction worker then exits with code 0". The proof folder of the test (proofs/QubesOS__qubes-issues__11383) doesn't name its tree in words, so the sentence doesn't name one either; the test link shows the failing assertion.

N5. The colon fragment coordinated with a clause (S6, S7). Fixed, see GPT N4.

N6. The fold lead-in across a colon (S6, T3). Fixed: "This excerpt leaves out steps 4 and 5 of the run, the two `--verify-only` runs. That option checks and decrypts the qube archives but doesn't unpack them, so it can't see this failure."

## Choice

Both critics chose A. A stays.
