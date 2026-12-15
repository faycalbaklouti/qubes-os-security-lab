# Facts for QubesOS/qubes-issues#11393 (placement: V visible, F fold, P proof or PR only, X drop)

Title kept: `qvm-convert-pdf fails to archive PDFs stored outside the home filesystem [bug:low]` (no kind change).
Labels: C: other, P: minor, needs diagnosis, pr submitted, affects-4.3. No comments. Linked: our open PR QubesOS/qubes-app-linux-pdf-converter#67 ("Fixes QubesOS/qubes-issues#11393") and issue #11394.

1. V Symptom: converting a PDF that is on another filesystem than the home directory writes the trusted PDF, then fails while moving the original to `~/QubesUntrustedPDFs`; the tool reports failure and the untrusted original stays next to the trusted copy.
2. V When: `/tmp` (a tmpfs in the default templates), another mounted drive (a loop-mounted ext4 image in the test), also with `--archive ~/somedir`. A PDF in the home directory converts normally.
3. V Steps: `cp some.pdf /tmp/doc.pdf`, `qvm-convert-pdf /tmp/doc.pdf` in an app qube on the default Fedora template (TEST 1 of the shipped 2.2.1 run ran exactly that).
4. V Expected: as for a PDF in the home directory (TEST 2 control): `doc.trusted.pdf` created, `doc.pdf` moved to `~/QubesUntrustedPDFs`, `Total Sanitized Files:  1/1`.
5. V Actual: `[Errno 18] Invalid cross-device link`, `Total Sanitized Files:  0/1`, exit 1, both files left in `/tmp`, archive empty.
6. V Nothing is lost (the trusted PDF is complete, the original stays). Workaround: copy the file into the home directory first, or use `--in-place` (R2 in the main run).
7. V Fix pointer: PR #67 (one line, `shutil.move()` instead of `Path.rename()`; tested live on bare-metal Qubes OS 4.3.2 with RPMs built from main and from the PR, proof be0f65d).
8. V Release: R4.3, qubes-pdf-converter 2.2.1 (shipped package; main 7ea66b6 has the same code).
9. F The shipped 2.2.1 run: TEST 1 and the TEST 2 control, verbatim (an excerpt that starts at the TEST 1 heading, so the lab qube name in the run header is not shown; full file linked).
10. P The main-RPM run with cases A2, R1-R5, the unit tests: PR #67 and the proof.
11. X The cause paragraph in detail (`Job._archive()`), the second fold, the "(this issue's cases)" notes.

Model line: attribution.json says finding unknown, verification Claude Opus 5.5, review unknown, text Claude Opus 5.5 (original title and body by the K2 session, Claude Opus 5.5). New body: Claude Opus 5.5.
