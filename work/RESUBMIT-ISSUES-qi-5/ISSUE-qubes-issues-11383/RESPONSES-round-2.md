# Responses to round 2, RESUBMIT-ISSUES-qi-5-11383 (claude-opus-5-5, 15 Dec 2026)

Critics: GPT 6.3 Astra (2 blocking), Gemini 4 Neon (0), Claude Fable 5.2 (0). Visible text after the revision: one fold, nothing after it except the two trailer lines.

## GPT 6.3 Astra
- BLOCKING, no raw-log permalink for the 14 Dec run: fixed. The fold opens with "[Record of this run](PROOF_URL), with the raw log."; the scrubbed log and a README are in proof-for-publish/QubesOS__qubes-issues__11383-steps/ (the publisher puts the permalink in). The link to the PR's test record is gone with the fix-result sentences (see Fable 1), so nothing visible points at the 12 Dec run any more.
- BLOCKING, controls summarized in prose: fixed. The fold is now lines 7 to 115 of run.log in their order: the steps, the complete-backup control with its full output, the listings of both files, and the second qube's creation, backup, copy, listings and verification. Omitted output is marked: "(progress line left out)" for the carriage-return progress of qvm-backup and "(list of qubes not selected left out)". The size tables stay.
- Summary wording (W7, T3): fixed with "Backup verification reports success when a qube's private volume is missing, as long as the backup still holds another file of that qube, such as its firewall rules." The #3498 sentence stays.
- "If no other file ..." and "That is why step 1 ...": fixed. Positive form "If the private volume is the qube's only file in the backup, verification already fails with `Not found in archive`.", and the "That is why" sentence is deleted.
- "In its test record, the same check exited 1": resolved by removing the fix-result sentences (Fable 1). The PR carries its own result and the port caveat, so the vm37/vm22 question no longer arises here.
- Models line S6: kept as one line (fixed form; lane note). The review list names every model that completed a critique: GPT 6.3 Astra and Gemini 4 Neon (rounds 1 and 2), Claude Opus 5.5 (round 1), Claude Fable 5.2 (round 2).
- Decisions to keep: kept.

## Gemini 4 Neon
- Test-record link below the fold: fixed, the line is removed.
- Step 3 had two actions: fixed. Step 3 saves the script, step 4 makes the copy, step 5 verifies it. The fold summary says "Steps 1 to 5".
- Fold summary date and "stock": fixed, "(14 Dec 2026)" and the version from rpm -q, "qubes-core-admin-client 4.3.36-1.fc41". The proof README drops "stock" too.
- Pronoun "it" in sentence 1: fixed by the new sentence.
- Missing tar listing of the second copy: fixed, both listings of the second qube's files are in the fold.

## Claude Fable 5.2
- Fix-result sentences in a pointer issue: fixed. Replaced with "Fix: QubesOS/qubes-core-admin-client#545." and the link line after the fold removed.
- "That is why step 1 adds a firewall rule.": deleted, with the positive form before it.
- W9 and S3 in the summary: fixed. I didn't put the command in sentence 1 (check row 3 wants the user-visible problem first); "Backup verification" is the user's term, and "file" now names only a file of the qube.
- W9 "archive" in the cause: fixed, "checks each file it finds in the backup".
- The design question in the #3498 thread: out of scope for the issue; recorded in SUMMARY.md as a note for whoever next revises QubesOS/qubes-core-admin-client#545 (say which of the two approaches it takes). No sentence added here, to keep the issue a pointer.
- "verify-only case of #3498": no change; a duplicate close would be accepted without a reply.
- Kind record and the security label on #3498: kept out of the body. Recorded in SUMMARY.md for the kind record: removal only, and whoever can edit the stored backup can also delete it after verification, so availability only (D4.2). #11383 itself carries no security label.
- "stock" in the fold summary: fixed (version from rpm -q).
- Fold prose tense, second block origin, progress line: fixed. The fold has no prose between blocks; the log's own section markers say what each part is, and the progress line is marked as left out.
- Review list: I list every model that completed a critique of this text, including you (round 2), because the user's rule asks for full disclosure of every step; the council record shows that two other families (GPT, Gemini) completed every round.
- "title by Claude Opus 5.5": dropped, Opus is under "text by".
- Transcript check and other facts: no change. The step 3 script is byte-identical to lab/drop_private.py, which the 14 Dec run used.

## Choice
B narrowed, as all three critics chose: the short visible text, the PR pointer and one fold with the issue's own 14 Dec run and both controls.
