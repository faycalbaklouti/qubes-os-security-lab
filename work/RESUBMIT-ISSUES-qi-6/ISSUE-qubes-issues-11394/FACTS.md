# Facts for QubesOS/qubes-issues#11394 (placement: V visible, F fold, P proof only, X drop)

Title kept: `PDF converter fails on a PDF whose title contains "Pages:" [bug:low]` (no kind change).
Labels: C: other, P: minor, needs diagnosis, affects-4.3. No comments. No PR: the issue was filed as issue only (ACTIONS.md 12 Dec), and non-security submissions are stopped (user, 14 Dec), so no PR is opened or offered now.

1. V Symptom: a PDF whose document title contains "Pages:" can't be converted; no trusted PDF is written, exit 1.
2. V Cause in the user's terms: the disposable reads the page count from `pdfinfo` and takes any line that contains `Pages:`; `pdfinfo` prints the title line first, so a title like `Summary (Pages: 1-4)` makes `int()` fail.
3. V How common: it needs that text in the document's metadata, so it doesn't come up often.
4. V Steps: `exiftool -Title='Summary (Pages: 1-4)' titled.pdf` (package `perl-Image-ExifTool`), then `qvm-convert-pdf titled.pdf`. The exiftool step was checked in a container (`logs/exiftool-repro-step.log`); the live run used a prepared PDF with the same title (proof README says so).
5. V Expected: `titled.trusted.pdf` is created.
6. V Actual: `error: invalid literal for int() with base 10: '           Summary (Pages'`, the qrexec-client-vm error, `Total Sanitized Files:  0/1`, exit 1.
7. V Cause pointer and fix in words: `if "Pages:" in line:` in `PdfRenderer.page_count()` (`qubespdfconverter/server.py`); `if line.startswith("Pages:"):` fixes it.
8. V Verification of that change: live on bare-metal Qubes OS 4.3.2, RPMs built from main 7ea66b6 and from main plus the change, installed in a template used by the client and its disposable: the titled PDF converts (1/1, one page); plain, three-page and password-protected PDFs still convert. Only the title field was tested. (Proof README, Result table and "Not tested".)
9. V Links: the proof README (be0f65d) and the tested patch file `patch/0001-server-read-the-page-count-only-from-the-Pages-line.patch` in it.
10. F The shipped 2.2.1 run, TEST 3 only (excerpt from its heading; no lab names in those lines).
11. X "A one-line PR with a unit test is ready if you want it." (an offer, T4; and no PR is planned), the main-RPM and patched folds (the proof page has them), the "How the test PDF was made" fold (the proof has it), the tests that belong to #11393.

Model line: attribution.json says finding unknown, verification Claude Opus 5.5, review unknown, text Claude Opus 5.5 (original by the K2 session). New body: Claude Opus 5.5.
