# RESPONSES, round 2 (author Claude Opus 5.5, 15 Dec 2026)

Round 2: blocking (GPT 6.3 Astra 3 blocking, 9 non-blocking; Gemini 4 Neon 4 blocking, 9 non-blocking; Gemini 4 Carbon timed out after 900 s). Every point is answered below. The two code blocks of the run (excerpt and fold) are unchanged byte for byte; the visible prose, the fold's summary and lead, the model line and the proof README changed.

## Gemini 4 Neon

B1. #10558 isn't a failed-worker case. Accepted: in #10558 `_restore_vm_data()` itself raised on `backup-header` and `restore_do()` caught it. The citation is gone. New text: "Since QubesOS/qubes-core-admin-client#520, `main` fails a restore when the worker reports an error. 4.3.36 lacks that change, so it logs any extraction error and still ends with `-> Done.`" (31cea81c, EVIDENCE-round-2.txt).

B2. The missing-chunk sentence is broader than its record. Accepted: the record shows the `unable to extract files` path only for the qube private volume missing its second chunk, in an uncompressed backup; the dom0-home case took another path. New text: "A separate test of an uncompressed backup took the same path without it. There a qube whose private volume had lost its second chunk got the same extraction error, and the restore exited 0 with an empty private volume (test record). Removing a chunk from the outer archive needs no passphrase." (the record repacks the outer tar without that member).

B3. The fold ties `--verify-only` to #3498 and #11383, and "each archive" is too broad. Accepted: the fold lead now says "`--verify-only` checks and decrypts the qube archives but doesn't unpack them, so it can't see this failure", without those issue numbers; the proof README says the same (restore.py at 4.3.36 unpacks `qubes.xml.000` through the worker, lines 1418-1427, and unlinks the qube archives, lines 1560-1563).

B4. The title wasn't written by Gemini 4 Carbon. Accepted: EVIDENCE.txt shows SPLIT2 (Claude Opus 5.5) opened the issue; R3 (Gemini 4 Carbon) drafted a later reply. The title clause is gone, since Claude Opus 5.5 is in "text by". The review list now names Gemini 4 Neon (rounds 1 and 2) and GPT 6.3 Astra (round 2).

N1. "misses" for absent data. Fixed: the summary now says the qube "can come back without part of its data".
N2. "exit code" twice. Fixed: "it ends with `-> Done.` and exits 0, so scripts that check its exit status miss the failure."
N3. Step 1 hides that the default rule is replaced. Fixed: "Create a qube whose firewall has a single `drop` rule instead of the default rule, and back it up:".
N4. Step 2 has three file names and "in which". Fixed: three short sentences ("Write a broken copy of the backup with the script. In that copy the `firewall.xml` archive of the qube isn't a tar file, and the script encrypts it with the same passphrase. The copy is `out/tar-error.bk`:").
N5. The colon tail and "this exit code". Fixed: "The extraction worker only logs the tar error and goes on: cleanup_tar2() in 4.3.36, and `main` has the same branch.", then the unit test, then the `main`/4.3.36 difference with named subjects.
N6. "Such a restore" and chained clauses. Fixed (B2).
N7. Link text and "raw log". Fixed: "The [test record of this run](...) holds its script and full log." TRACKER_SHA stays for the judge.
N8. "restore" twice in the fold summary. Fixed: "Restoring the broken copy, then a repacked copy with the original contents (...)". The title note goes to the orchestrator.
N9. Structure. Kept.

CHOICE: A. Kept.

## GPT 6.3 Astra

B1. The missing-chunk example generalizes. Fixed as Neon B2, in the form you proposed for keeping it.

B2. The run shows the command's exit status, not the worker's. Accepted: the text separates the code from the test. "The extraction worker only logs the tar error and goes on" (cleanup_tar2 at 4.3.36, same branch on `main`, EVIDENCE-round-2.txt) and "A unit test without the fix shows that the worker then exits with code 0" with a permalink to lines 258-268 of the published v2-regression-base.log (`test_bad_archive_fails_worker_but_later_archives_are_processed`: "assert worker.exitcode != 0 ... exitcode=0"; copy in this folder).

B3. The title attribution. Fixed as Neon B4.

N1. Sentence 1 repeats the title. Fixed: the summary leads with what the user meets ("A qube restored from a backup can come back without part of its data, for example with the default firewall rule instead of the rule in the backup.").
N2. Prerequisites. Fixed: "Run these in an empty directory in dom0, with a copy of craft545.py in it."
N3. "two errors". Fixed: "The restore reports both a firewall error and a tar error, then exits 0."
N4. "this exit code is what lets it report success". Fixed (Neon N5). #10558 is dropped (Neon B1).
N5. "by hand". Fixed: "I used the backup passphrase to make the broken archive."
N6. "an unchanged copy" and "The log leaves out". Fixed: "a repacked copy with the original contents" (the control is 20,480 bytes against the 51,200-byte original, run.log) and "This excerpt leaves out steps 4 and 5 of the run". The proof README now says "repacked with the original contents" too.
N7. TRACKER_SHA. For the judge (queue item).
N8. The S6 warning on the model line. Kept.

CHOICE: A. Kept.

## Gemini 4 Carbon
Timed out (900 s), no critique.
